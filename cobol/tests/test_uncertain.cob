      * Uncertain numbers: the _propagate form (called directly) and the
      * _u form (called through the generated C wrapper rmc_..._u).
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TEST-UNCERTAIN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "status.cpy".
       COPY "structs.cpy".
       01 VALS.
           05 VAL COMP-2 OCCURS 4 TIMES.
       01 SDS.
           05 SDV COMP-2 OCCURS 4 TIMES.
       01 GRAD.
           05 GRV COMP-2 OCCURS 4 TIMES.
       01 PLAIN COMP-2.
       01 RC BINARY-LONG.
       01 NULLP USAGE POINTER VALUE NULL.
       01 K BINARY-LONG.
       01 N-FAIL BINARY-LONG VALUE 0.
       01 M-P.
           05 MP-V COMP-2.
           05 MP-S COMP-2.
       01 M-R.
           05 MR-V COMP-2.
           05 MR-S COMP-2.
       01 M-S.
           05 MS-V COMP-2.
           05 MS-S COMP-2.
       01 M-E.
           05 ME-V COMP-2.
           05 ME-S COMP-2.
       PROCEDURE DIVISION.
       MAIN.
           MOVE 2000000.0 TO VAL(1)
           MOVE 0.5 TO VAL(2)
           MOVE 138000000.0 TO VAL(3)
           MOVE 0.85 TO VAL(4)
           CALL "rm_pressure_cylinder_thickness_hoop" USING
               BY VALUE VAL(1) VAL(2) VAL(3) VAL(4)
               BY REFERENCE PLAIN PRESSURE-DETAIL
               RETURNING RC
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 4
               MOVE 0 TO SDV(K)
           END-PERFORM
           MOVE 20000.0 TO SDV(1)
      * Standard deviations only, no correlation (NULL).
           CALL "rm_pressure_cylinder_thickness_hoop_propagate" USING
               BY REFERENCE VALS SDS
               BY VALUE NULLP
               BY REFERENCE PRESSURE-UNCERTAIN GRAD PRESSURE-DETAIL
               RETURNING RC
           PERFORM CHECK-RC-ZERO
           IF PRESSURE-UNCERTAIN-VALUE NOT = PLAIN
               PERFORM FAIL-ONE
           END-IF
      * std = |d t / d p| * sd(p) because only p has an sd
           IF FUNCTION ABS(PRESSURE-UNCERTAIN-STD-DEV
               - FUNCTION ABS(GRV(1)) * SDV(1)) >
               1.0E-12 * PRESSURE-UNCERTAIN-STD-DEV
               PERFORM FAIL-ONE
           END-IF
      * A negative standard deviation is an error.
           MOVE -1 TO SDV(2)
           CALL "rm_pressure_cylinder_thickness_hoop_propagate" USING
               BY REFERENCE VALS SDS
               BY VALUE NULLP
               BY REFERENCE PRESSURE-UNCERTAIN GRAD PRESSURE-DETAIL
               RETURNING RC
           IF RC NOT = PRESSURE-ERR-BAD-STD-DEV
               PERFORM FAIL-ONE
           END-IF
      * The _u form through the wrapper.
           MOVE VAL(1) TO MP-V
           MOVE 20000.0 TO MP-S
           MOVE VAL(2) TO MR-V
           MOVE 0 TO MR-S
           MOVE VAL(3) TO MS-V
           MOVE 0 TO MS-S
           MOVE VAL(4) TO ME-V
           MOVE 0 TO ME-S
           CALL "rmc_cylinder_thickness_hoop_u" USING
               BY REFERENCE M-P M-R M-S M-E
                   PRESSURE-UNCERTAIN PRESSURE-DETAIL
               RETURNING RC
           PERFORM CHECK-RC-ZERO
           IF PRESSURE-UNCERTAIN-VALUE NOT = PLAIN
               OR PRESSURE-UNCERTAIN-STD-DEV = 0
               PERFORM FAIL-ONE
           END-IF
           IF N-FAIL > 0
               DISPLAY "FAIL test_uncertain"
               MOVE 1 TO RETURN-CODE
           ELSE
               DISPLAY "PASS test_uncertain"
           END-IF
           STOP RUN.
       CHECK-RC-ZERO.
           IF RC NOT = 0
               PERFORM FAIL-ONE
           END-IF.
       FAIL-ONE.
           ADD 1 TO N-FAIL
           DISPLAY "FAIL status " RC.
