; Values Zed hides in private files, when the file matches `private_files`
; and `redact_private_values` is on. Keys stay visible; string and number
; values (IPs, tags, secrets in policy files) are redacted.
(pair
  value: (number) @redact)

(pair
  value: (string) @redact)

(array
  (number) @redact)

(array
  (string) @redact)

; A bare root value (the whole document is one string or number).
(document
  (number) @redact)

(document
  (string) @redact)

; Values left loose by error recovery while a file is mid-edit, e.g. inside
; an array that is not closed yet. Keeps completed values hidden while typing.
; Tradeoff: a bare string under ERROR may be an unfinished key, which is then
; hidden too; a query cannot tell the two apart.
(ERROR
  (number) @redact)

(ERROR
  (string) @redact)

; Text of a string still missing its closing quote (grammar v1.3.0+). Nested
; cases keep it as string_content under ERROR; the first element of an
; unclosed root array keeps only the anonymous string_text leaf. A root-level
; unclosed string recovers as a full string and is caught above. An unclosed
; key, e.g. `{"sec`, is hidden too.
(ERROR
  (string_content) @redact)

(ERROR
  "string_text" @redact)
