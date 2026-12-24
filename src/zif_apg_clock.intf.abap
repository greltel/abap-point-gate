"! <p class="shorttext synchronized" lang="EN">ABAP Point Gate clock</p>
"! System clock adapter. The implementing class is the only place in the
"! framework that asks the system for the date, so every consumer can be
"! tested against a fixed date instead of the real clock.
INTERFACE zif_apg_clock
  PUBLIC.

  "! Returns the current date in the time zone of the user.
  "! @parameter result | Date of the user in ABAP date format
  METHODS today
    RETURNING VALUE(result) TYPE d.

ENDINTERFACE.
