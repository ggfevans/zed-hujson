; Text objects (used by Vim mode). Consecutive comments form one object,
; so `gc` selects a whole comment block.
(comment)+ @comment.around
