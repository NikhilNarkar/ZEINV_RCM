"----------------------------------------------------------------------
" ZCL_EINV_RCM_RESET_REJECTED  (console class - run with F9 in ADT)
"
" Resets ONE test document whose IRN request ended UNKNOWN / REJECTED
" because the IRP returned a validation error (no IRN was created).
"
" Safety:
"  - only the document listed in the constants below
"  - stops if an IRN exists in ZEI_INVREFNUM
"  - stops unless the log message contains the expected IRP error code
"  - stops if the request status is not UNKNOWN or REJECTED
"
" Deletes: ZTEINV_RCM_REQ (request), ZTSD_EINV_JSON (payload),
"          ZTSD_EI_LOG (log)  -> document is back to NOT_QUEUED / Pending
"----------------------------------------------------------------------
CLASS zcl_einv_rcm_reset_rejected DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    CONSTANTS:
      gc_bukrs      TYPE bukrs  VALUE '1000',
      gc_docno      TYPE zteinv_rcm_req-docno VALUE '2700000010',
      gc_year       TYPE gjahr  VALUE '2026',
      gc_doc_type   TYPE zteinv_rcm_req-doc_type VALUE 'KR',
      gc_error_code TYPE string VALUE '5002'.   "IRP validation error seen
ENDCLASS.



CLASS zcl_einv_rcm_reset_rejected IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.

    "1. Never touch a document that has an IRN
    SELECT COUNT( * )
      FROM zei_invrefnum
      WHERE bukrs    = @gc_bukrs
        AND docno    = @gc_docno
        AND doc_year = @gc_year
        AND doc_type = @gc_doc_type
      INTO @DATA(lv_irn_cnt).

    IF lv_irn_cnt > 0.
      out->write( |STOP: IRN record exists for { gc_docno } - do not reset.| ).
      RETURN.
    ENDIF.

    "2. Request must exist and be UNKNOWN or REJECTED
    SELECT SINGLE req_status, attempt_count
      FROM zteinv_rcm_req
      WHERE bukrs    = @gc_bukrs
        AND docno    = @gc_docno
        AND doc_year = @gc_year
        AND doc_type = @gc_doc_type
      INTO @DATA(ls_req).

    IF sy-subrc <> 0.
      out->write( |STOP: no processing request found for { gc_docno }.| ).
      RETURN.
    ENDIF.

    IF ls_req-req_status <> 'UNKNOWN' AND ls_req-req_status <> 'REJECTED'.
      out->write( |STOP: status is { ls_req-req_status } - only UNKNOWN/REJECTED can be reset.| ).
      RETURN.
    ENDIF.

    "3. The log must show the IRP validation error (= IRP rejected, no IRN)
    SELECT SINGLE status, message
      FROM ztsd_ei_log
      WHERE bukrs    = @gc_bukrs
        AND docno    = @gc_docno
        AND doc_year = @gc_year
        AND doc_type = @gc_doc_type
      INTO @DATA(ls_log).

    IF sy-subrc <> 0
       OR ( ls_log-message NS gc_error_code AND ls_log-status NS gc_error_code ).
      out->write( |STOP: log does not contain IRP error { gc_error_code }. Check the log first.| ).
      out->write( |Log status : { ls_log-status }| ).
      out->write( |Log message: { ls_log-message }| ).
      RETURN.
    ENDIF.

    "4. Reset
    DELETE FROM zteinv_rcm_req
      WHERE bukrs    = @gc_bukrs
        AND docno    = @gc_docno
        AND doc_year = @gc_year
        AND doc_type = @gc_doc_type.
    DATA(lv_req) = sy-dbcnt.

    DELETE FROM ztsd_einv_json
      WHERE bukrs    = @gc_bukrs
        AND docno    = @gc_docno
        AND doc_year = @gc_year
        AND doc_type = @gc_doc_type.
    DATA(lv_json) = sy-dbcnt.

    DELETE FROM ztsd_ei_log
      WHERE bukrs    = @gc_bukrs
        AND docno    = @gc_docno
        AND doc_year = @gc_year
        AND doc_type = @gc_doc_type.
    DATA(lv_log) = sy-dbcnt.

    COMMIT WORK.

    out->write( |Reset { gc_docno }: request { lv_req }, JSON { lv_json }, log { lv_log } row(s) deleted.| ).
    out->write( |Document is back to Pending / NOT_QUEUED.| ).

  ENDMETHOD.

ENDCLASS.
