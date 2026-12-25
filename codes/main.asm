.MODEL SMALL
 
.STACK 100H

.DATA

; declare variables here 

;data
voter_count dw 0

voter_ids dw 100 dup(0)
voter_pins db 400 dup('0')
voter_names db 2000 dup('$')

voter_constituencies db 100 dup(0)
voter_status db 100 dup(0)
voter_approval db 100 dup(0) 


current_voter dw 0
attempts      db 3
entered_pin   db 4 dup(0)


 
;messages
welcome1 db "WELCOME TO THE VOTING SYSTEM$" 
welcome2 db 0DH, 0AH, "Select your desired service:$"
option1 db 0DH, 0AH, "1 - Login$"          
option2 db 0DH, 0AH, "2 - Registration$"  
msglogin1 db 0DH, 0AH, "LOGIN:$"
msgreg1 db 0DH, 0AH, "REGISTRATION:$" 


msg_id    db 0DH,0AH,"Voter ID (1-65535): $"
msg_name  db "Name (max 19 chars): $"
msg_pin   db "4-digit PIN: $"
msg_zone  db 0DH,0AH,"Constituency (1-3): $"
msg_full  db 0DH,0AH,"Voter list is full$"
msg_dup   db 0DH,0AH,"ID already registered$"
msg_bad   db 0DH,0AH,"Invalid input$"
msg_done  db 0DH,0AH,"Registered. Awaiting approval$"    


msg_noid    db 0DH,0AH,"ID not found$"
msg_wrong   db 0DH,0AH,"Wrong PIN",0DH,0AH,"$"
msg_locked  db 0DH,0AH,"Too many attempts$"
msg_hello   db 0DH,0AH,"Login successful. Welcome, $"
 

;macros
printmsg macro msg
    lea dx, msg
    mov ah, 09h
    int 21h
endm     
        
newline macro
    mov ah, 02h
    mov dl, 0Dh
    int 21h
    mov dl, 0Ah
    int 21h
endm   

clrscr macro
    mov ax, 0600h
    mov bh, 07h
    mov cx, 0000h
    mov dx, 184Fh
    int 10h

    mov ah, 02h
    mov bh, 00h
    mov dx, 0000h
    int 10h
endm

optionhandler macro option
    cmp option, 1h
    je login
    jmp registration
    
    
endm




.CODE
MAIN PROC

; initialize DS

MOV AX,@DATA
MOV DS,AX
 
; code starts here

MENU:  
printmsg welcome1

printmsg welcome2

printmsg option1

printmsg option2

newline

mov ah, 01h
int 21h
sub al, 30h   



optionhandler al


login:
    clrscr
    printmsg msglogin1
    CALL LOGINPROC
    mov ah, 01h        ; ANY KEYS
    int 21h
    clrscr
    jmp MENU

registration:
    clrscr
    printmsg msgreg1
    CALL REGISTER
    mov ah, 01h        ; ANY KEYS
    int 21h
    clrscr
    jmp MENU


 
ENDD:










 

;exit to DOS
               
MOV AX,4C00H
INT 21H

MAIN ENDP


; REGISTRATION
REGISTER PROC
    CMP voter_count, 100
    JB has_space
    printmsg msg_full
    RET
has_space:
    printmsg msg_id
    CALL READNUM
    CMP AX, 0
    JNE check_dup
    printmsg msg_bad
    RET
check_dup:
    MOV CX, voter_count
    JCXZ unique
    XOR SI, SI
dup_loop:
    CMP AX, voter_ids[SI]
    JNE next_id
    printmsg msg_dup
    RET
next_id:
    ADD SI, 2
    LOOP dup_loop
unique:
    MOV BX, voter_count
    SHL BX, 1
    MOV voter_ids[BX], AX

    printmsg msg_name
    MOV AX, voter_count
    MOV BL, 20
    MUL BL             ; AX = index * 20
    MOV DI, AX
    MOV CX, 19         ; keep the last '$'
name_loop:
    MOV AH, 01h
    INT 21h
    CMP AL, 0Dh
    JE name_done
    MOV voter_names[DI], AL
    INC DI
    LOOP name_loop
name_done:
    MOV voter_names[DI], '$'
    newline

    printmsg msg_pin
    MOV DI, voter_count
    SHL DI, 1
    SHL DI, 1          ; index * 4
    MOV CX, 4
pin_loop:
    MOV AH, 01h        ; PIN is shown
    INT 21h
    CMP AL, '0'
    JB pin_loop
    CMP AL, '9'
    JA pin_loop
    MOV voter_pins[DI], AL
    INC DI
    LOOP pin_loop 
    
    pin_enter:
    MOV AH, 01h        ; wait for Enter
    INT 21h
    CMP AL, 0Dh
    JNE pin_enter

    printmsg msg_zone
    CALL READNUM
    CMP AX, 1
    JB bad_zone
    CMP AX, 3
    JA bad_zone
    MOV BX, voter_count
    MOV voter_constituencies[BX], AL
    INC voter_count
    printmsg msg_done
    RET
bad_zone:
    printmsg msg_bad
    RET
REGISTER ENDP

READNUM PROC           ; result in AX
    XOR BX, BX
read_digit:
    MOV AH, 01h
    INT 21h
    CMP AL, 0Dh
    JE read_done
    CMP AL, '0'
    JB read_digit
    CMP AL, '9'
    JA read_digit
    SUB AL, '0'
    MOV AH, 0
    MOV CX, AX
    MOV AX, BX
    MOV DX, 10
    MUL DX
    ADD AX, CX
    MOV BX, AX
    JMP read_digit
read_done:
    newline
    MOV AX, BX
    RET
READNUM ENDP     




;LOGIN
LOGINPROC PROC
    printmsg msg_id
    CALL READNUM
    MOV CX, voter_count
    JCXZ no_id
    XOR SI, SI
find_id:
    CMP AX, voter_ids[SI]
    JE id_found
    ADD SI, 2
    LOOP find_id
no_id:
    printmsg msg_noid
    RET
id_found:
    SHR SI, 1               ; voter number
    MOV current_voter, SI
    MOV attempts, 3
ask_pin:
    printmsg msg_pin
    XOR SI, SI
    MOV CX, 4
read_pin:
    MOV AH, 01h
    INT 21h
    CMP AL, '0'
    JB read_pin
    CMP AL, '9'
    JA read_pin
    MOV entered_pin[SI], AL
    INC SI
    LOOP read_pin
login_enter:
    MOV AH, 01h             ; wait for Enter
    INT 21h
    CMP AL, 0Dh
    JNE login_enter
    newline

    MOV DI, current_voter
    SHL DI, 1
    SHL DI, 1               ; index * 4
    XOR SI, SI
    MOV CX, 4
check_pin:
    MOV AL, entered_pin[SI]
    CMP AL, voter_pins[DI]
    JNE wrong_pin
    INC SI
    INC DI
    LOOP check_pin

    printmsg msg_hello
    MOV AX, current_voter
    MOV BL, 20
    MUL BL                  ; AX = index * 20
    LEA DX, voter_names
    ADD DX, AX
    MOV AH, 09h
    INT 21h
    RET
wrong_pin:
    printmsg msg_wrong
    DEC attempts
    JNZ ask_pin
    printmsg msg_locked
    RET
LOGINPROC ENDP


    END MAIN