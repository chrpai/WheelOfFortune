; WOF3.ASM - part 3 of Wheel of Fortune: the records (the player, the winners, the hall of fame, the counters of the game).
; The main part calls it with api_part (A = 3), X = the function:
;   1 a puzzle was solved by the caller: records, millionaires (ST_MSG says what to tell)      2 load the player (ST_TOTAL, ST_WINS, ...)
;   3 the caller starts a game (the last player)                      4 a new puzzle was picked: the counters, the jackpot game
;   5 save the player (after the previous funds)
; Record layout: see WOFDEF.INC.
        .include "WOFDEF.INC"
        * = $E000
        #pf_header pf_enter, pf_input

pf_enter
        cmp #1
        bne _f2
        jmp f_win
_f2     cmp #2
        bne _f3
        jmp f_load
_f3     cmp #3
        bne _f4
        jmp f_last
_f4     cmp #4
        bne _f5
        jmp f_new
_f5     cmp #5
        bne _f6
        jsr get_handle
        jsr save_player
        jmp done
_f6     cmp #6
        bne done
        jmp f_bwin
done    clc
        lda #0
        rts

pf_input
        clc
        lda #PF_LEAVE
        rts

        .include "WOFHB.INC"

; player_slot: A = the record of the caller (16..47)
player_slot
        lda #0
        ldy #0
_p1     ldx HB,y
        beq _p3
        clc
        adc HB,y
        iny
        bne _p1
_p3     and #31
        clc
        adc #16
        rts

; clear_rec: SC_STORE = 32 zeros
clear_rec
        ldx #31
        lda #0
_cr     sta SC_STORE,x
        dex
        bpl _cr
        rts

; get_player: the caller's record into SC_STORE. C=1: there is none (or it is another player's)
get_player
        jsr player_slot
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_get
        bcs _gp0
        lda SC_STORE
        beq _gp0
        ldy #0
_gp1    lda SC_STORE+P_HANDLE,y
        cmp HB,y
        bne _gp0
        cmp #0
        beq _gp2
        iny
        bne _gp1
_gp2    clc
        rts
_gp0    sec
        rts

; f_load: ST_WINS, ST_TOTAL (24 bit), ST_MILLS, ST_BANKS, ST_PLAYED from the player's record (0 when there is none)
f_load  jsr get_handle
        jsr get_player
        bcc _l1
        jsr clear_rec
_l1     lda SC_STORE+P_WINS
        sta ST_WINS
        lda SC_STORE+P_WINS+1
        sta ST_WINS+1
        lda SC_STORE+P_MONEY
        sta ST_TOTAL
        lda SC_STORE+P_MONEY+1
        sta ST_TOTAL+1
        lda SC_STORE+P_MONEY+2
        sta ST_TOTAL3
        lda SC_STORE+P_MILLS
        sta ST_MILLS
        lda SC_STORE+P_BANKS
        sta ST_BANKS
        lda SC_STORE+P_PLAYED
        sta ST_PLAYED
        lda SC_STORE+P_PLAYED+1
        sta ST_PLAYED+1
        jmp done

; save_player: the caller's record from the state (the bonus fields stay as they are)
save_player
        jsr get_player
        bcc _sp1
        jsr clear_rec
        lda #1
        sta SC_STORE
        ldy #0
_sp0    lda HB,y
        sta SC_STORE+P_HANDLE,y
        beq _sp1
        iny
        bne _sp0
_sp1    lda ST_WINS
        sta SC_STORE+P_WINS
        lda ST_WINS+1
        sta SC_STORE+P_WINS+1
        lda ST_TOTAL
        sta SC_STORE+P_MONEY
        lda ST_TOTAL+1
        sta SC_STORE+P_MONEY+1
        lda ST_TOTAL3
        sta SC_STORE+P_MONEY+2
        lda ST_MILLS
        sta SC_STORE+P_MILLS
        lda ST_BANKS
        sta SC_STORE+P_BANKS
        lda ST_PLAYED
        sta SC_STORE+P_PLAYED
        lda ST_PLAYED+1
        sta SC_STORE+P_PLAYED+1
        lda ST_MSG
        and #1
        beq _sp2
        ldx #2                  ; a million just won: the date
_sp3    lda ST_DT,x
        sta SC_STORE+P_DATE,x
        dex
        bpl _sp3
_sp2    jsr player_slot
        ldx #<SC_STORE
        ldy #>SC_STORE
        jmp api_store_put

; getc: the counters (record 1) into SC_BUF
getc    lda #1
        ldx #<SC_BUF
        ldy #>SC_BUF
        jsr api_store_get
        bcs _gc0
        lda SC_BUF
        bne _gc9
_gc0    ldx #31
        lda #0
_gc1    sta SC_BUF,x
        dex
        bpl _gc1
        lda #1
        sta SC_BUF
_gc9    rts

putc    lda #1
        ldx #<SC_BUF
        ldy #>SC_BUF
        jmp api_store_put

; f_win: the puzzle was solved by the caller (ST_CASH is what was won and is in ST_TOTAL already)
f_win   jsr get_handle
        lda #0
        sta ST_MSG
        inc ST_WINS
        bne _w0
        inc ST_WINS+1
_w0     jsr api_clock           ; "2026/12/02 00:30:12": the date as year, month, day
        bcs _w0a
        sta PTR
        sty PTR+1
        ldy #2
        jsr dig2
        sta ST_DT
        ldy #5
        jsr dig2
        sta ST_DT+1
        ldy #8
        jsr dig2
        sta ST_DT+2
_w0a    lda ST_TOTAL            ; a million or more: a millionaire
        cmp #<1000000
        lda ST_TOTAL+1
        sbc #>1000000
        lda ST_TOTAL3
        sbc #1000000>>16
        bcc _w1
        lda ST_TOTAL
        sec
        sbc #<1000000
        sta ST_TOTAL
        lda ST_TOTAL+1
        sbc #>1000000
        sta ST_TOTAL+1
        lda ST_TOTAL3
        sbc #1000000>>16
        sta ST_TOTAL3
        lda #1
        sta ST_MSG
        inc ST_MILLS
        lda ST_MILLS
        cmp #10                 ; ten of them: a banker
        bcc _w1
        lda #0
        sta ST_MILLS
        inc ST_BANKS
_w1     jsr save_player
        lda R_FL                ; the game record is dead until the next puzzle is picked
        ora #$80
        sta R_FL
        jsr clear_rec           ; the last winner
        lda #1
        sta SC_STORE
        lda ST_REC+1
        sta SC_STORE+1
        lda ST_REC+2
        sta SC_STORE+2
        lda ST_DT
        sta SC_STORE+3
        lda ST_DT+1
        sta SC_STORE+4
        lda ST_DT+2
        sta SC_STORE+5
        lda ST_CASH
        sta SC_STORE+6
        lda ST_CASH+1
        sta SC_STORE+7
        lda ST_WINS
        sta SC_STORE+8
        lda ST_WINS+1
        sta SC_STORE+9
        ldy #0
_w4     lda HB,y
        sta SC_STORE+10,y
        beq _w5
        iny
        bne _w4
_w5     lda #2
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_put
        jsr getc                ; the ring of the last 8 winners: counter in record 1, the winners in 56..63
        lda SC_BUF+1
        and #7
        pha
        clc
        adc #1
        and #7
        sta SC_BUF+1
        jsr putc
        pla
        clc
        adc #56
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_put
        lda ST_PLAYED           ; the hall of fame: most games played, most puzzles won, most money, most in one game
        ldy ST_PLAYED+1
        jsr hv16
        lda #5
        ldx #2
        jsr hof
        lda ST_WINS
        ldy ST_WINS+1
        jsr hv16
        lda #6
        ldx #4
        jsr hof
        lda ST_TOTAL
        sta ST_HV
        lda ST_TOTAL+1
        sta ST_HV+1
        lda ST_TOTAL3
        sta ST_HV+2
        lda #7
        ldx #8
        jsr hof
        lda ST_CASH
        ldy ST_CASH+1
        jsr hv16
        lda #8
        ldx #16
        jsr hof
        jmp done

hv16    sta ST_HV
        sty ST_HV+1
        lda #0
        sta ST_HV+2
        rts

; hof: A = the record, X = a bit of ST_MSG, ST_HV = the value (24 bit): it goes in when it beats the one there
hof     sta ST_T1
        stx ST_T2
        lda ST_T1
        ldx #<SC_BUF
        ldy #>SC_BUF
        jsr api_store_get
        bcs _hn
        lda SC_BUF
        beq _hn
        lda SC_BUF+1
        cmp ST_HV
        lda SC_BUF+2
        sbc ST_HV+1
        lda SC_BUF+3
        sbc ST_HV+2
        bcs _hx                 ; the old value is as good
_hn     lda ST_MSG
        ora ST_T2
        sta ST_MSG
        ldx #31
        lda #0
_hn1    sta SC_BUF,x
        dex
        bpl _hn1
        lda #1
        sta SC_BUF
        ldx #2
_hn4    lda ST_HV,x
        sta SC_BUF+1,x
        dex
        bpl _hn4
        ldy #0
_hn2    lda HB,y
        sta SC_BUF+5,y
        beq _hn3
        iny
        bne _hn2
_hn3    lda ST_T1
        ldx #<SC_BUF
        ldy #>SC_BUF
        jsr api_store_put
_hx     rts

; dig2: (PTR),y and (PTR),y+1 are two digits: A = their value
dig2    lda (PTR),y
        sec
        sbc #'0'
        asl
        sta ST_T1
        asl
        asl
        clc
        adc ST_T1               ; tens * 10
        sta ST_T1
        iny
        lda (PTR),y
        sec
        sbc #'0'
        clc
        adc ST_T1
        rts

; f_bwin: the caller solved the bonus puzzle (ST_BPR = the prize, ST_BFL bit 1 = the smart bonus prize of $1500 too, ST_BSH = shard and line).
; The player's bonus wins and money, the last bonus winner (record 4), the ring of bonus winners (48..55, counter in record 1[2]), the hall of fame
; (9 and 10). ST_MSG: bit 0 a bonus million (and 3 a banker), bit 1 most bonus wins, bit 2 most bonus cash.
f_bwin  jsr get_handle
        lda #0
        sta ST_MSG
        jsr get_player
        bcc _b1
        jsr clear_rec
        lda #1
        sta SC_STORE
        ldy #0
_b0     lda HB,y
        sta SC_STORE+P_HANDLE,y
        beq _b1
        iny
        bne _b0
_b1     lda ST_BPR              ; the money: the prize and the smart bonus
        sta ST_HV
        lda ST_BPR+1
        sta ST_HV+1
        lda #0
        sta ST_HV+2
        lda ST_BFL
        and #2
        beq _b2
        lda ST_HV
        clc
        adc #<1500
        sta ST_HV
        lda ST_HV+1
        adc #>1500
        sta ST_HV+1
_b2     lda ST_HV               ; this win (kept for the records below)
        sta ST_PRZ
        lda ST_HV+1
        sta ST_PRZ+1
        lda SC_STORE+P_BCASH
        clc
        adc ST_HV
        sta SC_STORE+P_BCASH
        lda SC_STORE+P_BCASH+1
        adc ST_HV+1
        sta SC_STORE+P_BCASH+1
        lda SC_STORE+P_BCASH+2
        adc #0
        sta SC_STORE+P_BCASH+2
        inc SC_STORE+P_BWINS
        bne _b3
        inc SC_STORE+P_BWINS+1
_b3     lda SC_STORE+P_BCASH    ; a million of bonus money
        cmp #<1000000
        lda SC_STORE+P_BCASH+1
        sbc #>1000000
        lda SC_STORE+P_BCASH+2
        sbc #1000000>>16
        bcc _b4
        lda SC_STORE+P_BCASH
        sec
        sbc #<1000000
        sta SC_STORE+P_BCASH
        lda SC_STORE+P_BCASH+1
        sbc #>1000000
        sta SC_STORE+P_BCASH+1
        lda SC_STORE+P_BCASH+2
        sbc #1000000>>16
        sta SC_STORE+P_BCASH+2
        lda #1
        sta ST_MSG
        inc SC_STORE+P_BMILLS
        lda SC_STORE+P_BMILLS
        cmp #10
        bcc _b4
        lda #0
        sta SC_STORE+P_BMILLS
        inc SC_STORE+P_BANKS
_b4     ldx #2
_b5     lda ST_DT,x
        sta SC_STORE+P_DATE,x
        dex
        bpl _b5
        lda SC_STORE+P_BWINS    ; the hall of fame wants these after the player is saved: keep them
        sta ST_HV
        lda SC_STORE+P_BWINS+1
        sta ST_HV+1
        lda #0
        sta ST_HV+2
        jsr player_slot
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_put
        lda ST_HV               ; (the hall of fame call below changes SC_BUF only)
        pha
        lda ST_HV+1
        pha
        jsr clear_rec           ; the bonus winner
        lda #1
        sta SC_STORE
        lda ST_BSH
        sta SC_STORE+1
        lda ST_BSH+1
        sta SC_STORE+2
        lda ST_DT
        sta SC_STORE+3
        lda ST_DT+1
        sta SC_STORE+4
        lda ST_DT+2
        sta SC_STORE+5
        lda ST_PRZ
        sta SC_STORE+6
        lda ST_PRZ+1
        sta SC_STORE+7
        pla
        sta SC_STORE+9
        pla
        sta SC_STORE+8
        ldy #0
_b6     lda HB,y
        sta SC_STORE+10,y
        beq _b7
        iny
        bne _b6
_b7     lda #4
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_put
        jsr getc
        lda SC_BUF+2
        and #7
        pha
        clc
        adc #1
        and #7
        sta SC_BUF+2
        jsr putc
        pla
        clc
        adc #48
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_put
        jsr get_player          ; the hall of fame: bonus wins, bonus cash
        lda SC_STORE+P_BWINS
        ldy SC_STORE+P_BWINS+1
        jsr hv16
        lda #9
        ldx #2
        jsr hof
        lda SC_STORE+P_BCASH
        sta ST_HV
        lda SC_STORE+P_BCASH+1
        sta ST_HV+1
        lda SC_STORE+P_BCASH+2
        sta ST_HV+2
        lda #10
        ldx #4
        jsr hof
        jmp done

; f_last: the caller is the last player (and has started a game)
f_last  jsr get_handle
        lda #3                  ; turn1: is the caller the last player? If not, the first spin of the turn does not count
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_get
        lda #1
        sta ST_FIRST
        bcs _fl9
        lda SC_STORE
        beq _fl9
        ldy #0
_fl8    lda SC_STORE+1,y
        cmp HB,y
        bne _fl9
        cmp #0
        beq _fl7
        iny
        bne _fl8
_fl7    lda #0
        sta ST_FIRST
_fl9        inc ST_PLAYED
        bne _fl0
        inc ST_PLAYED+1
_fl0    jsr save_player
        jsr clear_rec
        lda #1
        sta SC_STORE
        ldy #0
_fl1    lda HB,y
        sta SC_STORE+1,y
        beq _fl2
        iny
        bne _fl1
_fl2    lda #3
        ldx #<SC_STORE
        ldy #>SC_STORE
        jsr api_store_put
        jmp done

; f_new: a new puzzle was picked (ST_REC): every 3rd one is a jackpot game that starts at $2500
f_new   jsr getc
        inc SC_BUF+5
        bne _n1
        inc SC_BUF+6
_n1     jsr putc
        lda SC_BUF+5            ; (hi + lo) mod 3 is the 16 bit number mod 3
        clc
        adc SC_BUF+6
        bcc _n2
        adc #0                  ; (256 = 1 mod 3: the carry counts one)
_n2     cmp #3
        bcc _n3
        sbc #3
        jmp _n2
_n3     cmp #0
        bne _n4
        lda R_FL
        ora #4
        sta R_FL
        lda #<2500
        sta R_JP
        lda #>2500
        sta R_JP+1
_n4     jmp done
