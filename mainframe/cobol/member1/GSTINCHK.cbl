identification division.
program-id. GSTINCHK.

data division.
working-storage section.
01 ws-base36-table pic x(36)
   value "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".
01 ws-i pic 99.
01 ws-table-index pic 99.
01 ws-character-found pic x.
01 ws-character-value pic 99.
01 ws-char pic x.
01 ws-product pic 999.
01 ws-quotient pic 99.
01 ws-remainder pic 99.
01 ws-sum pic 999.
01 ws-check-value pic 99.
01 ws-expected-char pic x.

linkage section.
01 lk-gstin pic x(15).
01 lk-gstin-length pic x(2).
01 lk-status pic x.

procedure division using lk-gstin lk-gstin-length lk-status.
main-procedure.
    move "I" to lk-status

    if lk-gstin-length not = "15" or
       lk-gstin = spaces
        goback
    end-if

    move zero to ws-sum
    perform varying ws-i from 1 by 1 until ws-i > 14
        move lk-gstin(ws-i:1) to ws-char
        perform lookup-base36
        if ws-character-found not = "Y"
            goback
        end-if

        if function mod(ws-i, 2) = 1
            compute ws-product = ws-character-value
        else
            compute ws-product = ws-character-value * 2
        end-if

        compute ws-quotient = function integer(ws-product / 36)
        compute ws-remainder = function mod(ws-product, 36)
        add ws-quotient to ws-sum
        add ws-remainder to ws-sum
    end-perform

    compute ws-check-value =
        function mod(36 - function mod(ws-sum, 36), 36)
    move ws-base36-table(ws-check-value + 1:1)
        to ws-expected-char

    if lk-gstin(15:1) = ws-expected-char
        move "V" to lk-status
    end-if

    goback.

lookup-base36.
    move "N" to ws-character-found
    move zero to ws-character-value
    perform varying ws-table-index from 1 by 1
        until ws-table-index > 36
        if ws-char = ws-base36-table(ws-table-index:1)
            move "Y" to ws-character-found
            compute ws-character-value = ws-table-index - 1
            exit perform
        end-if
    end-perform.
