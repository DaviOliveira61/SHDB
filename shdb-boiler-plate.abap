*&---------------------------------------------------------------------*
*& Report ZREPORT_ZVF01
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zreport_zvf01.

TABLES: rv60a, komfk.

TYPES:

  BEGIN OF ty_bdcdata,
    program  TYPE bdcdata-program,
    dynpro   TYPE bdcdata-dynpro,
    dynbegin TYPE bdcdata-dynbegin,
    fnam     TYPE bdcdata-fnam,
    fval     TYPE bdcdata-fval,
  END OF ty_bdcdata,

  BEGIN OF ty_message,
    cliente TYPE rf02d-kunnr,
    msgty   TYPE message-msgty,
    msgno   TYPE message-msgno,
    msgtx   TYPE message-msgtx,
  END OF   ty_message.

DATA:
  it_bdcdata TYPE TABLE OF ty_bdcdata,
  it_msg     TYPE TABLE OF bdcmsgcoll,
  it_message TYPE TABLE OF ty_message.

DATA et_return TYPE bapiret2_t.


SELECTION-SCREEN BEGIN OF BLOCK b_docs WITH FRAME TITLE TEXT-001.

  SELECT-OPTIONS r_vbeln FOR komfk-vbeln NO INTERVALS.

SELECTION-SCREEN END OF BLOCK b_docs.



START-OF-SELECTION.

  LOOP AT r_vbeln INTO DATA(l_vbeln).

    PERFORM shdb_montar_dados USING l_vbeln-low.
    PERFORM shdb_executa_transacao.
    PERFORM shdb_gerar_log.
  ENDLOOP.

  cl_rmsl_message=>display( et_return ).
  CLEAR: et_return.

*&---------------------------------------------------------------------*
*& Form shdb_preencher_bdc
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM shdb_preencher_bdc USING dynbegin TYPE bdcdata-dynbegin
                              name  TYPE bdcdata-program
*                              value  TYPE bdcdata-dynpro
                              value	TYPE any
                              fnam  TYPE bdcdata-fnam
                              "fval  TYPE bdcdata-fval
                              fval TYPE any.

  APPEND INITIAL LINE TO it_bdcdata ASSIGNING FIELD-SYMBOL(<fs_bdcdata>).
  <fs_bdcdata>-program  = name.
  <fs_bdcdata>-dynpro   = value.
  <fs_bdcdata>-dynbegin = dynbegin.
  <fs_bdcdata>-fnam     = fnam.
  <fs_bdcdata>-fval     = fval.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form shdb_montar_dados
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM shdb_montar_dados USING vbeln TYPE likp-vbeln.

  DATA: mensagem TYPE char60.
  DATA: lv_fval TYPE bdcdata-fnam.
  DATA: lv_varkey     TYPE bapicondct-varkey,
        lv_valid_to   TYPE bapicondct-valid_to,
        lv_valid_from TYPE bapicondct-valid_from.

  TYPES: BEGIN OF ty_item_categ,
           pstyv TYPE lips-pstyv,
           qtd   TYPE i,
         END OF ty_item_categ.

  DATA lv_item_dif TYPE abap_bool VALUE abap_false.

  DATA: lt_item_categ TYPE TABLE OF ty_item_categ,
        ls_item_categ TYPE ty_item_categ.

  SELECT *
     FROM lips
    INTO TABLE @DATA(lt_lips)
    WHERE vbeln = @l_vbeln-low.

  IF sy-subrc = 0.
    LOOP AT lt_lips INTO DATA(ls_lips_item).

      DATA(lv_primeiro) = lt_lips[ 1 ]-pstyv.

      IF lv_primeiro <> ls_lips_item-pstyv AND lv_item_dif <> abap_true.
        lv_item_dif = abap_true.

      ENDIF.

      MOVE-CORRESPONDING ls_lips_item TO ls_item_categ.
      ls_item_categ-qtd = 1.
      COLLECT ls_item_categ INTO lt_item_categ.
    ENDLOOP.

    READ TABLE lt_lips TRANSPORTING NO FIELDS WITH KEY pstyv = 'ZLIB'.

    IF sy-subrc <> 0.
      lv_item_dif = abap_false.
    ENDIF.

    DATA(lv_qtd_categ) = lines( lt_item_categ ).
  ENDIF.

  PERFORM shdb_sapgui_progress_indicator USING mensagem.

  PERFORM shdb_preencher_bdc USING abap_true
                                  'SAPMV60A'
                                  '0102'
                                  ''
                                  ''.

  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'KOMFK-VBELN(01)'.
  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '/00'.
  PERFORM shdb_preencher_bdc USING '' '' space 'KOMFK-VBELN(01)' vbeln.

  IF lv_item_dif = abap_true.

    DATA lv_contador TYPE p20_mlege VALUE '01'.
    DATA lv_vtext TYPE char20.

    WHILE lv_contador <= '02'.

      lv_vtext = |*TVFKT-VTEXT({ lv_contador ALPHA = IN })|.

      PERFORM shdb_preencher_bdc USING abap_true
                                  'SAPMV60A'
                                  '0103'
                                  ''
                                  ''.

      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' lv_vtext.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=UEBP'.

      PERFORM shdb_preencher_bdc USING abap_true
                                    'SAPMV60A'
                                    '0104'
                                    ''
                                    ''.

      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'VBRP-POSNR(01)'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=PFDE'.

      PERFORM shdb_preencher_bdc USING abap_true
                                      'SAPMV60A'
                                      '6002'
                                      ''
                                      ''.

      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=PFKO'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'VBRP-KTGRM'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLKACB'.

      IF lv_contador = '01'.
        LOOP AT lt_item_categ INTO DATA(ls_itm_categ) WHERE pstyv <> 'ZLIB'.
          PERFORM shdb_preencher_bdc USING abap_true
                                            'SAPMV60A'
                                            '6002'
                                            ''
                                            ''.

          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=INEX'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'KOMV-KSCHL(01)'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLV69A'.

        ENDLOOP.
      ELSE.
        LOOP AT lt_item_categ INTO DATA(ls_itm_categ_outros) WHERE pstyv = 'ZLIB'.
          PERFORM shdb_preencher_bdc USING abap_true
                                            'SAPMV60A'
                                            '6002'
                                            ''
                                            ''.

          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=INEX'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'KOMV-KSCHL(01)'.
          PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLV69A'.

        ENDLOOP.
      ENDIF.
      IF lv_contador = '01'.
        PERFORM shdb_preencher_bdc USING abap_true
                                    'SAPMV60A'
                                    '6002'
                                    ''
                                    ''.

        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=BACK'.
        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLV69A'.
        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'KOMV-KSCHL(01)'.
        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLV69A'.

        PERFORM shdb_preencher_bdc USING abap_true
                                    'SAPMV60A'
                                    '0104'
                                    ''
                                    ''.

        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'VBRK-FKART'.
        PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=BACK'.
      ENDIF.

      ADD 1 TO lv_contador.
    ENDWHILE.
  ELSE.

    PERFORM shdb_preencher_bdc USING abap_true
                                    'SAPMV60A'
                                    '0104'
                                    ''
                                    ''.

    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'VBRP-POSNR(01)'.
    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=PFDE'.

    PERFORM shdb_preencher_bdc USING abap_true
                                    'SAPMV60A'
                                    '6002'
                                    ''
                                    ''.


    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=PFKO'.
    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'VBRP-KTGRM'.
    PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLKACB'.


    LOOP AT lt_lips INTO DATA(ls_lips).
      PERFORM shdb_preencher_bdc USING abap_true
                                        'SAPMV60A'
                                        '6002'
                                        ''
                                        ''.

      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=INEX'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'KOMV-KSCHL(01)'.
      PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLV69A'.
    ENDLOOP.

  ENDIF.

  PERFORM shdb_preencher_bdc USING abap_true
                                  'SAPMV60A'
                                  '6002'
                                  ''
                                  ''.

  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_OKCODE' '=SICH'.
  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPMV60A'.
  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_CURSOR' 'KOMV-KSCHL(01)'.
  PERFORM shdb_preencher_bdc USING '' '' space 'BDC_SUBSCR' 'SAPLV69A'.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form shdb_sapgui_progress_indicator
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> MENSAGEM
*&      --> PERFORM
*&      --> SHDB_PREENCHER_BDC
*&      --> ABAP_TRUE
*&      --> P_
*&      --> P_
*&      --> P_
*&      --> P_
*&---------------------------------------------------------------------*
FORM shdb_sapgui_progress_indicator  USING    p_mensagem TYPE char60.

  CALL FUNCTION 'SAPGUI_PROGRESS_INDICATOR'
    EXPORTING
      percentage = 10
      text       = p_mensagem.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form shdb_executa_transacao
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM shdb_executa_transacao .

  DATA: vg_mode(1)    TYPE c VALUE 'N',                " informa o Modo do Call Transaction
        vg_texto(100) TYPE c,                         " Texto para o Indicator
        vg_s          TYPE c VALUE 'S',               " Informa o Update do call Transaction
        vg_message    TYPE message VALUE IS INITIAL.  " variavel que recebe retorno

  "  Chama a trasação informada usando a tabela 'IT_BDCDATA que na verdade
  " é um shdb que vai automátiza o processo até o ultimo registro, existe
  " dois metodos de ver o processo, no 'MODE se colocar 'N' vc não visualiza
  " o processo, agora se vc coloca 'A' no 'MODE vc terá que apertar 'Enter
  " por processo e depois de efetuar o processo por registro ele popula a
  " tabela 'IT_MSG com os dados de retorno,se foi realizado com exito, ou se
  " deu algum problema.
  CLEAR: it_msg, it_msg[].

  DATA vg_options TYPE ctu_params.

  vg_options-dismode = vg_mode.
  vg_options-updmode = vg_s.
  vg_options-racommit = abap_true.

  CALL TRANSACTION 'VF01' USING         it_bdcdata
                          OPTIONS FROM vg_options
                          MESSAGES INTO it_msg.          "#EC CI_CALLTA

  CLEAR it_bdcdata.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form shdb_gerar_log
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM shdb_gerar_log .

  DATA: message    TYPE message-msgtx.

  LOOP AT it_msg INTO DATA(ls_msg).
    CLEAR: message.
    MESSAGE ID ls_msg-msgtyp  TYPE    ls_msg-msgtyp
                              NUMBER  ls_msg-msgnr
                              WITH    ls_msg-msgv1 ls_msg-msgv2 ls_msg-msgv3 ls_msg-msgv4
                              INTO    message.
    APPEND VALUE #( type       = ls_msg-msgtyp
                    id         = ls_msg-msgid
                    number     = ls_msg-msgnr
                    message    = message
                    message_v1 = ls_msg-msgv1
                    message_v2 = ls_msg-msgv2
                    message_v3 = ls_msg-msgv3
                    message_v4 = ls_msg-msgv4 ) TO et_return.
  ENDLOOP.
  CLEAR: it_msg, it_msg[].

ENDFORM.