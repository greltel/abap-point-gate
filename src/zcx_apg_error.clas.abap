"! <p class="shorttext synchronized">ABAP Point Gate error</p>
"! Central exception of the ABAP Point Gate framework. Every error raised
"! by the framework carries a message from message class ZAPG, selected
"! via one of the textid constants, together with the relevant attributes.
CLASS zcx_apg_error DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_t100_dyn_msg.
    INTERFACES if_t100_message.

    CONSTANTS:
      "! Class &1 does not exist
      BEGIN OF class_not_found,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '001',
        attr1 TYPE scx_attrname VALUE 'CLASS_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF class_not_found.

    CONSTANTS:
      "! Class &1 does not implement interface &2
      BEGIN OF interface_not_implemented,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '002',
        attr1 TYPE scx_attrname VALUE 'CLASS_NAME',
        attr2 TYPE scx_attrname VALUE 'INTERFACE_NAME',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF interface_not_implemented.

    CONSTANTS:
      "! Instantiation of class &1 failed
      BEGIN OF instantiation_failed,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '003',
        attr1 TYPE scx_attrname VALUE 'CLASS_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF instantiation_failed.

    CONSTANTS:
      "! No value found in context for name &1
      BEGIN OF context_value_missing,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '004',
        attr1 TYPE scx_attrname VALUE 'CONTEXT_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF context_value_missing.

    CONSTANTS:
      "! Context value &1 is stored but empty
      BEGIN OF context_value_empty,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '011',
        attr1 TYPE scx_attrname VALUE 'CONTEXT_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF context_value_empty.

    CONSTANTS:
      "! Context value &1 cannot be converted to the requested type
      BEGIN OF context_conversion_failed,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '005',
        attr1 TYPE scx_attrname VALUE 'CONTEXT_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF context_conversion_failed.

    CONSTANTS:
      "! Evaluation of activation class &1 failed
      BEGIN OF toggle_evaluation_failed,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '008',
        attr1 TYPE scx_attrname VALUE 'CLASS_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF toggle_evaluation_failed.

    CONSTANTS:
      "! Handler &1 failed at point &2, sequence &3
      BEGIN OF handler_failed,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '012',
        attr1 TYPE scx_attrname VALUE 'CLASS_NAME',
        attr2 TYPE scx_attrname VALUE 'POINT_ID',
        attr3 TYPE scx_attrname VALUE 'SEQNO',
        attr4 TYPE scx_attrname VALUE '',
      END OF handler_failed.

    CONSTANTS:
      "! Class &1 is not released for ABAP Cloud
      BEGIN OF class_not_released,
        msgid TYPE symsgid      VALUE 'ZAPG',
        msgno TYPE symsgno      VALUE '015',
        attr1 TYPE scx_attrname VALUE 'CLASS_NAME',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF class_not_released.

    "! Name of the class involved in the error
    DATA class_name     TYPE string READ-ONLY.
    "! Name of the interface the class is expected to implement
    DATA interface_name TYPE string READ-ONLY.
    "! Name of the context entry involved in the error
    DATA context_name   TYPE string READ-ONLY.
    "! Point whose handler failed
    DATA point_id       TYPE zapg_point_id READ-ONLY.
    "! Sequence number of the gate whose handler failed
    DATA seqno          TYPE zapg_seqno READ-ONLY.

    "! Creates the exception with an optional T100 key and attributes.
    "! @parameter textid         | T100 key (one of the textid constants)
    "! @parameter previous       | Original exception being wrapped
    "! @parameter class_name     | Class name for message placeholder
    "! @parameter interface_name | Interface name for message placeholder
    "! @parameter context_name   | Context entry name for message placeholder
    "! @parameter point_id       | Point ID for message placeholder
    "! @parameter seqno          | Gate sequence number for message placeholder
    METHODS constructor
      IMPORTING textid         LIKE if_t100_message=>t100key OPTIONAL
                !previous      LIKE previous                 OPTIONAL
                class_name     TYPE string                   OPTIONAL
                interface_name TYPE string                   OPTIONAL
                context_name   TYPE string                   OPTIONAL
                point_id       TYPE zapg_point_id            OPTIONAL
                seqno          TYPE zapg_seqno               OPTIONAL.

  PROTECTED SECTION.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcx_apg_error IMPLEMENTATION.
  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).

    me->class_name     = class_name.
    me->interface_name = interface_name.
    me->context_name   = context_name.
    me->point_id       = point_id.
    me->seqno          = seqno.

    CLEAR me->textid.
    IF textid IS INITIAL.
      if_t100_message~t100key = if_t100_message=>default_textid.
    ELSE.
      if_t100_message~t100key = textid.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
