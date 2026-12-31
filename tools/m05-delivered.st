(* Course lab file for M05-E05: written by the course for this lab, not a real plant program. *)
(* Compressor control for a gas storage tank (GST) and a high-pressure tank (HPT). Pressures in bar. *)
PROGRAM compressor_control
  VAR_INPUT
    gst : INT;          (* gas storage tank pressure *)
    hpt : INT;          (* high-pressure tank pressure *)
    stop_cmd : BOOL;    (* operator STOP *)
  END_VAR
  VAR_OUTPUT
    compressor : BOOL;
  END_VAR
  VAR
    hpt_start : INT := 60;    (* start the compressor below this pressure *)
    hpt_stop : INT := 95;     (* stop the compressor at this pressure *)
    gst_min : INT := 50;      (* never run the storage tank empty *)
  END_VAR

  IF stop_cmd OR gst <= gst_min THEN
    compressor := FALSE;
  ELSIF hpt < hpt_start THEN
    compressor := TRUE;
  ELSIF hpt >= hpt_stop THEN
    compressor := FALSE;
  END_IF;
END_PROGRAM
(* build tag: WAIF\Q@@ *)
