"""Show the course OPC UA server's certificate. It only asks: it never opens a session, reads or writes a value.

Run it in the attacker terminal of the course lab:  python3 /course/tools/opcua_cert.py

It sends one GetEndpoints request (the question "how can I connect to you?"), takes the server certificate from a
secured endpoint (an endpoint without security may carry no certificate), and prints the certificate's name and issuer
(organisation O and locality L), whether it is signed by its own key, its validity dates and its SHA-256 fingerprint.
"""
import argparse
import asyncio
import datetime
import hashlib
import logging
import os
import socket
import sys

HINT = "Run this in the attacker terminal: your computer has no route into the lab."


def _name(n):
    """The organisation (O) and locality (L) of an X.509 name, e.g. 'O=Bar Ltd, L=Foo'."""
    from cryptography.x509.oid import NameOID
    parts = []
    for label, oid in (("O", NameOID.ORGANIZATION_NAME), ("L", NameOID.LOCALITY_NAME)):
        for a in n.get_attributes_for_oid(oid):
            parts.append(f"{label}={a.value}")
    return ", ".join(parts) or "(no organisation or locality)"


def _until(cert):
    d = getattr(cert, "not_valid_after_utc", None) or cert.not_valid_after.replace(tzinfo=datetime.timezone.utc)
    return d


def _from(cert):
    d = getattr(cert, "not_valid_before_utc", None) or cert.not_valid_before.replace(tzinfo=datetime.timezone.utc)
    return d


def signed_by_own_key(cert):
    """True if the certificate's signature checks out with the certificate's own public key."""
    from cryptography.exceptions import InvalidSignature
    from cryptography.hazmat.primitives.asymmetric import ec, padding, rsa
    key = cert.public_key()
    try:
        if isinstance(key, rsa.RSAPublicKey):
            key.verify(cert.signature, cert.tbs_certificate_bytes, padding.PKCS1v15(), cert.signature_hash_algorithm)
        elif isinstance(key, ec.EllipticCurvePublicKey):
            key.verify(cert.signature, cert.tbs_certificate_bytes, ec.ECDSA(cert.signature_hash_algorithm))
        else:
            return False
    except (InvalidSignature, ValueError, TypeError):
        return False
    return True


def describe(der: bytes) -> dict:
    """Everything the tool prints, from the certificate's DER bytes (no network)."""
    from cryptography import x509
    cert = x509.load_der_x509_certificate(der)
    own = signed_by_own_key(cert)
    return {
        "name": _name(cert.subject),
        "issuer": _name(cert.issuer),
        "own_key": own,
        "self_signed": own and cert.issuer == cert.subject,
        "valid_from": _from(cert),
        "valid_until": _until(cert),
        "fingerprint": hashlib.sha256(der).hexdigest(),
    }


def report(info: dict) -> str:
    fp = info["fingerprint"]
    return "\n".join([
        f"name:                   {info['name']}",
        f"issuer:                 {info['issuer']}",
        f"signed by its own key:  {'yes' if info['own_key'] else 'no'}",
        f"valid from:             {info['valid_from']:%Y-%m-%d} (UTC)",
        f"valid until:            {info['valid_until']:%Y-%m-%d} (UTC)",
        f"fingerprint (SHA-256):  {' '.join(fp[i:i + 8] for i in range(0, 64, 8))}",
    ])


def check_line(info: dict) -> str:
    """One line for ./lab check M05-E06 (it runs this tool in the attacker container)."""
    return (f"self_signed={'yes' if info['self_signed'] else 'no'} fingerprint={info['fingerprint']} "
            f"until={info['valid_until']:%Y}")


def pick_certificate(endpoints):
    """The server certificate of the first secured endpoint that carries one (security mode other than None)."""
    for ep in endpoints:
        mode = getattr(ep.SecurityMode, "value", ep.SecurityMode)
        if mode != 1 and ep.ServerCertificate:   # MessageSecurityMode: 1 = None, 2 = Sign, 3 = SignAndEncrypt
            return ep
    return None


async def endpoints(url: str, timeout: float):
    from asyncua import Client
    client = Client(url=url, timeout=timeout)
    return await client.connect_and_get_server_endpoints()   # GetEndpoints on a temporary channel: no session


def main():
    parser = argparse.ArgumentParser(description="Show the course OPC UA server's certificate (asks only, changes nothing).")
    parser.add_argument("--host", default="172.18.0.5", help="the OPC UA server's address (default: the lab's, 172.18.0.5)")
    parser.add_argument("--port", type=int, default=4840, help="the OPC UA port (default: 4840)")
    parser.add_argument("--check", action="store_true", help=argparse.SUPPRESS)   # one line for ./lab check M05-E06
    args = parser.parse_args()
    # Outside the lab, any address (172.18.0.5 too) can be a real machine on a company network:
    # the script sends nothing unless it runs from the read-only course folder in the lab's attacker terminal.
    in_lab = socket.gethostname() == "attack-machine" and os.path.realpath(__file__).startswith("/course/tools/")
    if not in_lab:
        sys.exit(f"Not in the lab's attacker terminal: here, {args.host} can be another machine.\n" + HINT)
    try:
        import asyncua  # noqa: F401
        import cryptography  # noqa: F401
    except ImportError:
        sys.exit("asyncua or cryptography is not installed here.\n" + HINT)
    logging.basicConfig(level=logging.CRITICAL)
    url = f"opc.tcp://{args.host}:{args.port}/freeopcua/server/"
    try:
        eps = asyncio.run(endpoints(url, 4))
    except Exception as e:   # asyncua raises many kinds; any of them means no answer
        sys.exit(f"No answer from the OPC UA server at {args.host}:{args.port} ({type(e).__name__}).\n" + HINT)
    ep = pick_certificate(eps)
    if ep is None:
        sys.exit("The server offers no secured endpoint with a certificate.")
    info = describe(bytes(ep.ServerCertificate))
    if args.check:
        print(check_line(info))
        return
    print(f"The OPC UA server at {args.host}:{args.port} shows this certificate:")
    print(report(info))


if __name__ == "__main__":
    main()
