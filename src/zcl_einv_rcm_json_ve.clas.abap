"----------------------------------------------------------------------
" ZCL_EINV_RCM_JSON_VE
" Virtual element EINVJSONPRETTY of ZC_BILLING_INV_RCM:
" shows the stored E-Invoice JSON (EINVJSON) pretty-printed.
" Display only - the stored/sent JSON is not changed.
"----------------------------------------------------------------------
CLASS zcl_einv_rcm_json_ve DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.

    CLASS-METHODS pretty
      IMPORTING iv_json        TYPE string
      RETURNING VALUE(rv_json) TYPE string.

ENDCLASS.



CLASS zcl_einv_rcm_json_ve IMPLEMENTATION.

  METHOD if_sadl_exit_calc_element_read~get_calculation_info.

    IF line_exists( it_requested_calc_elements[ table_line = 'EINVJSONPRETTY' ] ).
      INSERT CONV #( 'EINVJSON' ) INTO TABLE et_requested_orig_elements.
    ENDIF.

  ENDMETHOD.


  METHOD if_sadl_exit_calc_element_read~calculate.

    LOOP AT it_original_data ASSIGNING FIELD-SYMBOL(<ls_orig>).

      DATA(lv_index) = sy-tabix.

      ASSIGN COMPONENT 'EINVJSON' OF STRUCTURE <ls_orig> TO FIELD-SYMBOL(<lv_json>).
      CHECK sy-subrc = 0.

      READ TABLE ct_calculated_data ASSIGNING FIELD-SYMBOL(<ls_calc>) INDEX lv_index.
      CHECK sy-subrc = 0.

      ASSIGN COMPONENT 'EINVJSONPRETTY' OF STRUCTURE <ls_calc> TO FIELD-SYMBOL(<lv_pretty>).
      CHECK sy-subrc = 0.

      <lv_pretty> = pretty( CONV string( <lv_json> ) ).

    ENDLOOP.

  ENDMETHOD.


  METHOD pretty.
    "Line breaks + 4-space indent; indent uses non-breaking spaces (U+00A0)
    "so the UI does not collapse it. Text inside "strings" is kept as is.

    CHECK iv_json IS NOT INITIAL.

    DATA(lv_nl)  = cl_abap_char_utilities=>newline.
    DATA(lv_cr)  = substring( val = cl_abap_char_utilities=>cr_lf len = 1 ).
    DATA(lv_ht)  = cl_abap_char_utilities=>horizontal_tab.
    DATA(lv_sp)  = cl_abap_conv_codepage=>create_in( )->convert( source = CONV xstring( 'C2A0' ) ).
    DATA(lv_tab) = repeat( val = lv_sp occ = 4 ).
    DATA(lv_len) = strlen( iv_json ).
    DATA(lv_pos) = 0.
    DATA(lv_lvl) = 0.
    DATA lv_in_str TYPE abap_bool.
    DATA lv_esc    TYPE abap_bool.

    WHILE lv_pos < lv_len.
      DATA(lv_ch) = substring( val = iv_json off = lv_pos len = 1 ).
      lv_pos += 1.

      IF lv_in_str = abap_true.
        rv_json &&= lv_ch.
        IF lv_esc = abap_true.
          lv_esc = abap_false.
        ELSEIF lv_ch = '\'.
          lv_esc = abap_true.
        ELSEIF lv_ch = '"'.
          lv_in_str = abap_false.
        ENDIF.
        CONTINUE.
      ENDIF.

      CASE lv_ch.
        WHEN '"'.
          lv_in_str = abap_true.
          rv_json &&= lv_ch.

        WHEN '{' OR '['.
          "empty {} / [] stays on one line
          IF lv_pos < lv_len
             AND ( substring( val = iv_json off = lv_pos len = 1 ) = '}'
                OR substring( val = iv_json off = lv_pos len = 1 ) = ']' ).
            rv_json &&= lv_ch && substring( val = iv_json off = lv_pos len = 1 ).
            lv_pos += 1.
          ELSE.
            lv_lvl += 1.
            rv_json &&= lv_ch && lv_nl && repeat( val = lv_tab occ = lv_lvl ).
          ENDIF.

        WHEN '}' OR ']'.
          lv_lvl = nmax( val1 = lv_lvl - 1 val2 = 0 ).
          rv_json &&= lv_nl && repeat( val = lv_tab occ = lv_lvl ) && lv_ch.

        WHEN ','.
          rv_json &&= lv_ch && lv_nl && repeat( val = lv_tab occ = lv_lvl ).

        WHEN ':'.
          rv_json &&= `: `.

        WHEN ` ` OR lv_nl OR lv_ht OR lv_cr.
          "drop whitespace outside strings

        WHEN OTHERS.
          rv_json &&= lv_ch.
      ENDCASE.
    ENDWHILE.

  ENDMETHOD.

ENDCLASS.

