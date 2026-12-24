"! <p class="shorttext synchronized" lang="EN">ABAP Point Gate logger</p>
"! Keeps what the execution suppresses. The implementing class decides where
"! an entry is stored, so the execution can be tested without writing a log.
INTERFACE zif_apg_logger
  PUBLIC.

  "! Records that a handler failed. An implementation must not raise: a log
  "! that cannot be written must not abort the host process.
  "! @parameter failure | Names handler, point and sequence; its previous is the exception of the handler
  METHODS log_handler_failure
    IMPORTING failure TYPE REF TO zcx_apg_error.

ENDINTERFACE.
