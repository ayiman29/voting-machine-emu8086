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


admin_pass dw 1234

cand_count dw 0
cand_names db 180 dup('$')   ; 9 names x 20
cand_zones db 9 dup(0)
cand_votes db 9 dup(0)
new_zone   db 0
new_offset dw 0      
appr_index   dw 0
pending      db 0
                         
                     



 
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


option3     db 0DH,0AH,"3 - Admin$"
msg_apass   db 0DH,0AH,"Admin password: $"
msg_denied  db 0DH,0AH,"Access denied$"
msg_amenu   db 0DH,0AH,"ADMIN: 1 - Add Candidate, 2 - Approve Voters, 3 - Back",0DH,0AH,"$"
msg_cname   db 0DH,0AH,"Candidate name: $"
msg_zfull   db 0DH,0AH,"Constituency already has 3 candidates$"
msg_cdup    db 0DH,0AH,"Candidate already exists$"
msg_cdone   db 0DH,0AH,"Candidate added$"          
msg_vid      db 0DH,0AH,"ID: $"
msg_vname    db 0DH,0AH,"Name: $"
msg_vzone    db 0DH,0AH,"Constituency: $"
msg_ask      db 0DH,0AH,"Approve? (y/n): $"
msg_approved db 0DH,0AH,"Approved$"
msg_nopend   db 0DH,0AH,"No pending voters$"
msg_pending  db 0DH,0AH,"Awaiting admin approval$"
                                                         
                                                         
                                          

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
    local not_login, not_reg, not_admin

    cmp option, 1
    jne not_login
    jmp login
not_login:
    cmp option, 2
    jne not_reg
    jmp registration
not_reg:
    cmp option, 3
    jne not_admin
    jmp go_admin
not_admin:
    jmp MENU           ; invalid choice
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

printmsg option3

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
    
    
go_admin:
    clrscr
    CALL ADMINPROC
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
    MOV BX, current_voter
    CMP voter_approval[BX], 1
    JE is_approved
    printmsg msg_pending
    RET
is_approved:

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
    JZ locked_out
    JMP ask_pin        ; JMP can reach further
locked_out:
    printmsg msg_locked
    RET
LOGINPROC ENDP  




;candidate
; ADMIN
ADMINPROC PROC
    printmsg msg_apass
    CALL READNUM
    CMP AX, admin_pass
    JE admin_menu
    printmsg msg_denied
    MOV AH, 01h             ; any key
    INT 21h
    RET
admin_menu:
    printmsg msg_amenu
    MOV AH, 01h
    INT 21h
    CMP AL, '3'
    JE admin_back
    CMP AL, '1'
    JE do_cand
    CMP AL, '2'
    JE do_approve
    JMP admin_menu
do_cand:
    CALL ADDCAND
    JMP admin_menu
do_approve:
    CALL APPROVE
    JMP admin_menu
admin_back:
    RET
ADMINPROC ENDP

; CANDIDATE REGISTRATION
ADDCAND PROC
    printmsg msg_zone
    CALL READNUM
    CMP AX, 1
    JB c_badzone
    CMP AX, 3
    JBE c_zone_ok
c_badzone:
    printmsg msg_bad
    RET
c_zone_ok:
    MOV new_zone, AL

    ; count candidates in this constituency
    XOR DL, DL
    XOR BX, BX
    MOV CX, cand_count
    JCXZ c_has_space
c_count:
    CMP cand_zones[BX], AL
    JNE c_count_next
    INC DL
c_count_next:
    INC BX
    LOOP c_count
    CMP DL, 3
    JB c_has_space
    printmsg msg_zfull
    RET
c_has_space:
    printmsg msg_cname
    MOV AX, cand_count
    MOV BL, 20
    MUL BL                  ; AX = index * 20
    MOV new_offset, AX
    MOV DI, AX
    MOV CX, 19
c_name:
    MOV AH, 01h
    INT 21h
    CMP AL, 0Dh
    JE c_name_done
    MOV cand_names[DI], AL
    INC DI
    LOOP c_name
c_name_done:
    MOV cand_names[DI], '$'
    newline
    CMP DI, new_offset      ; empty name?
    JE c_badzone

    ; compare with existing names
    MOV CX, cand_count
    JCXZ c_save
    XOR BX, BX
c_next:
    MOV SI, BX
    MOV DI, new_offset
c_char:
    MOV AL, cand_names[SI]
    CMP AL, cand_names[DI]
    JNE c_differ
    CMP AL, '$'
    JE c_same
    INC SI
    INC DI
    JMP c_char
c_differ:
    ADD BX, 20
    LOOP c_next
c_save:
    MOV BX, cand_count
    MOV AL, new_zone
    MOV cand_zones[BX], AL
    INC cand_count
    printmsg msg_cdone
    RET
c_same:
    printmsg msg_cdup
    RET
ADDCAND ENDP 


; VOTER APPROVAL
APPROVE PROC
    MOV appr_index, 0
    MOV pending, 0
ap_loop:
    MOV SI, appr_index
    CMP SI, voter_count
    JB ap_check
    JMP ap_end
ap_check:
    CMP voter_approval[SI], 0
    JE ap_show
    JMP ap_next
ap_show:
    MOV pending, 1

    printmsg msg_vid
    MOV BX, appr_index
    SHL BX, 1
    MOV AX, voter_ids[BX]
    CALL PRINTNUM

    printmsg msg_vname
    MOV AX, appr_index
    MOV BL, 20
    MUL BL
    LEA DX, voter_names
    ADD DX, AX
    MOV AH, 09h
    INT 21h

    printmsg msg_vzone
    MOV BX, appr_index
    MOV AL, voter_constituencies[BX]
    MOV AH, 0
    CALL PRINTNUM

    printmsg msg_ask
    MOV AH, 01h
    INT 21h
    CMP AL, 'y'
    JE ap_yes
    CMP AL, 'Y'
    JNE ap_next
ap_yes:
    MOV BX, appr_index
    MOV voter_approval[BX], 1
    printmsg msg_approved
ap_next:
    INC appr_index
    JMP ap_loop
ap_end:
    CMP pending, 0
    JNE ap_done
    printmsg msg_nopend
ap_done:
    RET
APPROVE ENDP

PRINTNUM PROC           ; prints AX
    MOV BX, 10
    XOR CX, CX
pn_split:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE pn_split
pn_print:
    POP DX
    ADD DL, '0'
    MOV AH, 02h
    INT 21h
    LOOP pn_print
    RET
PRINTNUM ENDP


    END MAIN