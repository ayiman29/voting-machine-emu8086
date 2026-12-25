.MODEL SMALL
 
.STACK 100H

.DATA

; declare variables here 

prompt1 db "Hello World!$"

.CODE
MAIN PROC

; initialize DS

MOV AX,@DATA
MOV DS,AX
 
; code starts here
lea dx, prompt1
mov ah, 09
int 21h






 

;exit to DOS
               
MOV AX,4C00H
INT 21H

MAIN ENDP
    END MAIN
