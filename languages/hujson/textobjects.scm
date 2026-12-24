; Text objects (used by Vim mode). Consecutive comments form one object,
; so an operator plus `gc` (e.g. `dgc`, `ygc`) acts on a whole comment block.
(comment)+ @comment.around
