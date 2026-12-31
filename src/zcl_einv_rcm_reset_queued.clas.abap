CLASS zcl_einv_rcm_reset_queued DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.

CLASS zcl_einv_rcm_reset_queued IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.

    TYPES tt_docnos TYPE STANDARD TABLE OF zteinv_rcm_req-docno WITH EMPTY KEY.

    DATA(lt_docs) = VALUE tt_docnos(
      ( '5100000023' )
      ( '5100000024' )
    ).

    LOOP AT lt_docs INTO DATA(lv_docno).

      " Safety check: never delete if an IRN or processing log already exists
      SELECT COUNT( * )
        FROM zei_invrefnum
        WHERE bukrs    = '1000'
          AND docno    = @lv_docno
          AND doc_year = '2026'
          AND doc_type = 'RE'
        INTO @DATA(lv_irn_cnt).

      SELECT COUNT( * )
        FROM ztsd_ei_log
        WHERE bukrs    = '1000'
          AND docno    = @lv_docno
          AND doc_year = '2026'
          AND doc_type = 'RE'
        INTO @DATA(lv_log_cnt).

      IF lv_irn_cnt > 0 OR lv_log_cnt > 0.
        out->write( |Skipped { lv_docno }: IRN ({ lv_irn_cnt }) or Log ({ lv_log_cnt }) already exists.| ).
        CONTINUE.
      ENDIF.

      " Delete request only if still QUEUED with 0 attempts
      DELETE FROM zteinv_rcm_req
        WHERE bukrs         = '1000'
          AND docno         = @lv_docno
          AND doc_year      = '2026'
          AND doc_type      = 'RE'
          AND proc_mode     = 'P'
          AND req_status    = 'QUEUED'
          AND attempt_count = 0.

      DATA(lv_req_del) = sy-dbcnt.

      IF lv_req_del = 1.
        DELETE FROM ztsd_einv_json
          WHERE bukrs    = '1000'
            AND docno    = @lv_docno
            AND doc_year = '2026'
            AND doc_type = 'RE'.

        out->write( |Reset { lv_docno }: deleted { lv_req_del } req row and { sy-dbcnt } JSON row(s).| ).
      ELSE.
        out->write( |Skipped { lv_docno }: no QUEUED (attempt 0) row found.| ).
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
