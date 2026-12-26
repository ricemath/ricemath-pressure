      * One invalid input for each plain function: every input is -1.
      * The call must return a status other than 0 and set the detail.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TEST-INVALID.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LST ASSIGN TO "cobol/generated/functions.txt"
               ORGANIZATION LINE SEQUENTIAL FILE STATUS IS LST-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD LST.
       01 LST-LINE PIC X(100).
       WORKING-STORAGE SECTION.
       COPY "status.cpy".
       COPY "structs.cpy".
       COPY "work.cpy".
       01 LST-STATUS PIC XX.
       01 K BINARY-LONG.
       01 N-OK BINARY-LONG VALUE 0.
       01 N-FAIL BINARY-LONG VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           OPEN INPUT LST
           IF LST-STATUS NOT = "00"
               DISPLAY "cannot open functions.txt"
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM UNTIL LST-STATUS NOT = "00"
               READ LST
               IF LST-STATUS = "00"
                   PERFORM ONE-FUNCTION
               END-IF
           END-PERFORM
           CLOSE LST
           DISPLAY "invalid: " N-OK " ok, " N-FAIL " failed"
           IF N-FAIL > 0 OR N-OK = 0
               DISPLAY "FAIL test_invalid"
               MOVE 1 TO RETURN-CODE
           ELSE
               DISPLAY "PASS test_invalid"
           END-IF
           STOP RUN.
       ONE-FUNCTION.
           MOVE SPACES TO FN-NAME
           MOVE LST-LINE(13:) TO FN-NAME
           MOVE 0 TO HANDLED
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 12
               MOVE -1 TO IN-VAL(K)
           END-PERFORM
           COPY "dispatch.cpy".
           IF HANDLED = 1
               IF RC = 0 OR PRESSURE-DETAIL-KIND NOT = RC
                   ADD 1 TO N-FAIL
                   DISPLAY "FAIL " FUNCTION TRIM(FN-NAME) " status " RC
               ELSE
                   ADD 1 TO N-OK
               END-IF
           END-IF.
