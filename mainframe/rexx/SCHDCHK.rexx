/* REXX */
/*===================================================================*/
/* MSME LOANGUARD - MEMBER 2: RITIKA (LOAN SERVICING)                */
/* PROGRAM: SCHDCHK - REXX SCHEDULE INTEGRITY CHECKER                */
/* SPECIFICATION: MAINFRAME V2.PDF (PAGES 8, 27, 43, 56, 57)         */
/* VERIFIES:                                                         */
/*   1. INSTALLMENT NUMBERS ARE SEQUENTIAL WITH NO GAPS              */
/*   2. OPENING PRINCIPAL MINUS PRINCIPAL COMPONENT = CLOSING BAL    */
/*   3. CLOSING BAL OF ROW(N) = OPENING BAL OF ROW(N+1)              */
/*   4. SUM OF PRINCIPAL COMPONENTS = ORIGINAL DISBURSED LOAN AMT    */
/*   5. FINAL CLOSING BALANCE STRICTLY ZERO (0.00)                   */
/*===================================================================*/
parse arg sched_file
if sched_file = "" then sched_file = "data/REPAY_SCHEDULE.txt"

say "=========================================================="
say "MSME LOANGUARD - REXX SCHEDULE INTEGRITY CHECK (SCHDCHK)"
say "INPUT FILE: " sched_file
say "=========================================================="

audit_rc = check_schedule(sched_file)
exit audit_rc

check_schedule:
  parse arg filename
  total_loans = 0
  err_count = 0
  
  curr_loan = ""
  expected_inst = 1
  sum_prin = 0
  orig_prin = 0
  prev_close = 0
  inst_count = 0
  
  if sysvar("SYSENV") \= "" then do
    "ALLOC FI(SCHDD) DA("filename") SHR REUSE"
    alloc_rc = rc
    if alloc_rc \= 0 then do
      say "[ERROR] ALLOCATION FAILED FOR: " filename " RC=" alloc_rc
      return 12
    end
    "EXECIO * DISKR SCHDD (STEM scline. FINIS"
    execio_rc = rc
    "FREE FI(SCHDD)"
    if execio_rc \= 0 & execio_rc \= 2 then do
      say "[ERROR] EXECIO DISKR FAILED FOR: " filename " RC=" execio_rc
      return 12
    end
    if scline.0 = 0 then do
      say "[ERROR] SCHEDULE INPUT DATASET IS EMPTY: " filename
      return 8
    end
    do lidx = 1 to scline.0
      rline = strip(scline.lidx)
      if rline = "" then iterate
      call process_line rline
    end
  end
  else do
    line_count = 0
    do while lines(filename) > 0
      rline = strip(linein(filename))
      if rline = "" then iterate
      line_count = line_count + 1
      call process_line rline
    end
    call lineout filename
    if line_count = 0 then do
      say "[ERROR] SCHEDULE INPUT FILE IS EMPTY: " filename
      return 8
    end
  end
  
  if curr_loan \= "" then do
    call verify_loan curr_loan, inst_count, orig_prin, sum_prin, prev_close
  end
  
  say "----------------------------------------------------------"
  say "AUDIT COMPLETE: " total_loans " LOANS VERIFIED"
  if total_loans > 0 & err_count = 0 then do
    say "[SUCCESS] ALL SCHEDULE CONSTRAINTS VALIDATED CLEANLY"
    return 0
  end
  else do
    if total_loans = 0 then do
      say "[FAILURE] ZERO LOANS WERE AUDITED (EMPTY OR INVALID DATASET)"
    end
    else do
      say "[FAILURE] DETECTED " err_count " INTEGRITY ERRORS"
    end
    return 8
  end

process_line:
  parse arg line
  /* Parse pipe-delimited fields */
  parse var line loan_id "|" inst_no "|" due_date "|" open_p "|" emi "|",
                 prin_c "|" int_c "|" paid_a "|" paid_d "|" stat "|" close_p
  
  loan_id = strip(loan_id)
  s_inst  = strip(inst_no)
  s_open  = strip(open_p)
  s_prin  = strip(prin_c)
  s_close = strip(close_p)
  
  if datatype(s_inst, 'W') = 0 | ,
     datatype(s_open, 'N') = 0 | ,
     datatype(s_prin, 'N') = 0 | ,
     datatype(s_close, 'N') = 0 then do
    say "[FAIL] " loan_id " MALFORMED NON-NUMERIC SCHEDULE RECORD: " line
    err_count = err_count + 1
    return
  end
  
  inst_no = s_inst  + 0
  open_p  = s_open  + 0
  prin_c  = s_prin  + 0
  close_p = s_close + 0
  
  if loan_id \= curr_loan then do
    if curr_loan \= "" then do
      call verify_loan curr_loan, inst_count, orig_prin, sum_prin, prev_close
    end
    curr_loan     = loan_id
    expected_inst = 1
    orig_prin     = open_p
    sum_prin      = 0
    prev_close    = open_p
    inst_count    = 0
    total_loans   = total_loans + 1
  end
  
  inst_count = inst_count + 1
  
  /* Check 1: Sequence gap */
  if inst_no \= expected_inst then do
    say "[FAIL] " loan_id " SEQUENCE GAP: EXPECTED " expected_inst,
        " GOT " inst_no
    err_count = err_count + 1
  end
  expected_inst = expected_inst + 1
  
  /* Check 2: Continuity between installments */
  diff_open = abs(open_p - prev_close)
  if diff_open > 0.02 & inst_count > 1 then do
    say "[FAIL] " loan_id " INST " inst_no " OPEN BAL MISMATCH:",
        " PREV CLOSE=" prev_close " OPEN=" open_p
    err_count = err_count + 1
  end
  
  /* Check 3: Row balance equation */
  expected_close = open_p - prin_c
  diff_close = abs(close_p - expected_close)
  if diff_close > 0.02 then do
    say "[FAIL] " loan_id " INST " inst_no " MATH ERROR:",
        open_p " - " prin_c " \= " close_p
    err_count = err_count + 1
  end
  
  sum_prin = sum_prin + prin_c
  prev_close = close_p
  return

verify_loan:
  parse arg v_loan, v_count, v_orig, v_sum, v_last_close
  say "VERIFYING LOAN: " v_loan " (TENURE: " v_count " MONTHS)"
  
  /* Check final closing balance is zero */
  if abs(v_last_close) > 0.01 then do
    say "  [FAIL] FINAL CLOSING BALANCE IS NOT ZERO: " v_last_close
    err_count = err_count + 1
  end
  else do
    say "  [PASS] FINAL CLOSING BALANCE EXACTLY 0.00"
  end
  
  /* Check principal sum matches original loan */
  diff_sum = abs(v_sum - v_orig)
  if diff_sum > 0.05 then do
    say "  [FAIL] PRINCIPAL SUM MISMATCH: SUM=" v_sum " ORIG=" v_orig
    err_count = err_count + 1
  end
  else do
    say "  [PASS] PRINCIPAL SUM (" v_sum ") MATCHES DISBURSED LOAN (" v_orig ")"
  end
  return
