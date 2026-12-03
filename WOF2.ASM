; WOF2.ASM - part 2 of Wheel of Fortune: the rules (spin, consonant, vowel, solve, free spin question).
; The main part calls it with api_part (A = 2): X = the function, Y = a byte.
;   0 spin the wheel                      1 a consonant (the letter is ST_LINE)
;   2 buy a vowel (ST_LINE = "B x")      3 solve (ST_LINE = "*" and the answer)
;   4 the answer to the free spin question (Y = 1 yes, 0 no)
;   5 may the caller solve? C=1: no, the message was shown
; The state is PF_STATE (shared with the main part and part 1), the game is ST_REC (R_ names). A solved puzzle sets
; ST_WON: the main part picks the next puzzle.
        .include "WOFDEF.INC"
        * = $E000
        #pf_header pf_enter, pf_input

pf_enter
        sty ST_T1
        cmp #0
        bne _f1
        jmp f_spin
_f1     cmp #1
        bne _f2
        jmp f_cons
_f2     cmp #2
        bne _f3
        jmp f_vowel
_f3     cmp #3
        bne _f4
        jmp f_solve
_f4     cmp #4
        bne _f5
        jmp f_ask
_f5     cmp #5
        bne _f6
        jmp f_pre
_f6     cmp #6
        bne done
        jmp f_use
done    clc
        lda #0
        rts

pf_input
        clc
        lda #PF_LEAVE
        rts

; ---------------------------------------------------------------- the wheel

; the 24 spots of the wheel (Game.ANS): 1..11 = $100 $150 $200 $250 $300 $400 $450 $500 $600 $750 $1000,
; 12 FREESPIN, 13 SURPRISE, 14 LOSETURN, 15 BANKRUPT
spots   .byte 15, 10, 4, 5, 3, 1, 8, 6, 5, 12, 3, 1
        .byte 13, 2, 7, 14, 6, 4, 3, 2, 6, 9, 4, 5
vlo     .byte <100, <150, <200, <250, <300, <400, <450, <500, <600, <750, <1000
vhi     .byte >100, >150, >200, >250, >300, >400, >450, >500, >600, >750, >1000
surmap  .byte 1, 2, 3, 3, 2, 1  ; Surprise: 1 a free spin, 2 a free vowel, 3 money for the next consonant

f_spin
        lda ST_PHASE
        beq _s0
        lda #<s_gfirst
        ldy #>s_gfirst
        jsr say
        jmp done
_s0     lda #0
        sta ST_T4
        jsr hidden_stats        ; C=1: half of the letters or more are shown: spot 19 becomes $1000
        bcc _s1
        lda R_FL
        and #2
        bne _s1
        lda R_FL
        ora #2
        sta R_FL
        inc ST_T4               ; "We will now add $1000 to the Wheel!" after the spin
_s1     lda R_LAST
        bne _s2
        jsr api_rand            ; the first spin of a puzzle: any spot
        jmp _s3
_s2     jsr api_rand            ; sticky wheel (v6.80): 12 to 24 spots on from the last one
        ldx #13
        jsr modx
        clc
        adc #12
        clc
        adc R_LAST
        sec
        sbc #1
_s3     ldx #24
        jsr modx
        sta ST_T2
        clc
        adc #1
        sta R_LAST
        ldx ST_T2
        lda spots,x
        cpx #18
        bne _s4
        lda R_FL                ; spot 19: JACKPOT in a jackpot game (until a try fails), else $1000 later
        and #12
        cmp #4
        bne _s3a
        lda #16
        jmp _s4
_s3a    lda R_FL
        and #2
        beq _s3b
        lda #11
        jmp _s4
_s3b    lda spots,x
_s4     sta ST_SPOT
        ldx ST_FIRST            ; turn1: the first spin of a turn that is Lose Turn or Bankrupt is spun again
        beq _s5
        ldx #0
        stx ST_FIRST
        cmp #14
        beq _s1
        cmp #15
        beq _s1
_s5     cmp #16
        beq _jack
        cmp #12
        bcc _money
        beq _free
        cmp #13
        beq _sur
        cmp #14
        beq _lose
        jmp _bank
_money  tax
        lda vlo-1,x
        sta ST_VAL
        lda vhi-1,x
        sta ST_VAL+1
        lda #1
        sta ST_PHASE
        lda #<s_spun
        ldy #>s_spun
        jsr say
        lda ST_VAL
        ldy ST_VAL+1
        jsr api_num
        jsr eol
        jmp _fin
_free   lda #<s_free
        ldy #>s_free
        jsr say
        jsr add_free
        jmp _fin
_sur    jsr api_rand
        ldx #6
        jsr modx
        tax
        lda surmap,x
        cmp #1
        bne _sv
        lda #<s_sur1
        ldy #>s_sur1
        jsr say
        jsr add_free
        jmp _fin
_sv     cmp #2
        bne _sm
        lda #1
        sta ST_FVS
        lda #<s_sur2
        ldy #>s_sur2
        jsr say
        jmp _fin
_sm     jsr api_rand            ; $1000 to $1500 for the next consonant
        ldx #11
        jsr modx
        tax
        lda #<1000
        sta ST_VAL
        lda #>1000
        sta ST_VAL+1
_sm1    cpx #0
        beq _sm2
        lda ST_VAL
        clc
        adc #50
        sta ST_VAL
        bcc _sm3
        inc ST_VAL+1
_sm3    dex
        jmp _sm1
_sm2    lda #1
        sta ST_PHASE
        lda #<s_sur3
        ldy #>s_sur3
        jsr say
        lda ST_VAL
        ldy ST_VAL+1
        jsr api_num
        jsr eol
        jmp _fin
_jack   lda #1                  ; JACKPOT: the caller must guess the puzzle (the main part asks for the answer)
        sta ST_JPTRY
        lda #<s_jack
        ldy #>s_jack
        jsr say
        lda R_JP
        ldy R_JP+1
        jsr api_num
        jsr eol
        clc
        lda #2
        rts
_lose   lda #2
        sta ST_PEND
        lda #<s_lose
        ldy #>s_lose
        jmp _ask
_bank   lda #1
        sta ST_PEND
        lda #<s_bank
        ldy #>s_bank
_ask    ldx ST_FREE
        beq _noask
        jsr say
        lda #<s_useq            ; a free spin saves the turn: ask
        ldy #>s_useq
        jsr say
        lda #3
        sta ST_KEYS
        lda #1
        jsr api_mode
        jmp _fin
_noask  lda #0                  ; no free spin: it counts at once
        sta ST_T1
        jsr apply_pend
_fin    lda ST_T4
        beq _fx
        lda #<s_addw
        ldy #>s_addw
        jsr say2
_fx     jmp done

; f_use: U, use $300 of the previous funds (once per game)
f_use   jsr can_u
        bcs _u1
        lda #<s_nouse
        ldy #>s_nouse
        jsr say
        jmp done
_u1     lda ST_CASH
        clc
        adc #<300
        sta ST_CASH
        lda ST_CASH+1
        adc #>300
        sta ST_CASH+1
        lda ST_TOTAL
        sec
        sbc #<300
        sta ST_TOTAL
        lda ST_TOTAL+1
        sbc #>300
        sta ST_TOTAL+1
        lda ST_TOTAL3
        sbc #0
        sta ST_TOTAL3
        lda #1
        sta ST_USED
        lda #<s_use
        ldy #>s_use
        jsr say
        jmp done

        .include "WOFU.INC"

; the answer to the question: Y was 1 for yes
f_ask
        lda ST_T1
        beq _an
        dec ST_FREE
        lda ST_PEND
        pha
        lda #0
        sta ST_PEND
        pla
        lda #<s_used
        ldy #>s_used
        jsr say
        jmp done
_an     jsr apply_pend
        jmp done

; apply_pend: the bad spot counts: Bankrupt takes the round cash, Lose Turn just ends the turn
apply_pend
        lda ST_PEND
        cmp #1
        bne _ap2
        lda #0
        sta ST_CASH
        sta ST_CASH+1
        lda #<s_bank2
        ldy #>s_bank2
        jmp _ap9
_ap2    lda #<s_lose2
        ldy #>s_lose2
_ap9    pha
        lda #0
        sta ST_PEND
        sta ST_PHASE
        pla
        jmp say

add_free
        lda ST_FREE
        cmp #99
        bcs _af
        inc ST_FREE
_af     lda ST_FREE
        ldy #0
        jsr api_num
        jmp eol

; ---------------------------------------------------------------- consonant, vowel

f_cons
        lda ST_LINE
        jsr is_vowel
        bcc _c1
        lda #<s_consonly
        ldy #>s_consonly
        jsr say
        jmp done
_c1     lda ST_LINE
        jsr guess
        bcc _c2
        lda #<s_dup
        ldy #>s_dup
        jsr say
        jmp done
_c2     lda #0
        sta ST_PHASE            ; a guess always ends the spin
        lda ST_COUNT
        bne _c3
        jsr say_no
        jmp _c9
_c3     jsr times               ; ST_MV = value * count
        jsr add_mv
        lda #<s_yes1
        ldy #>s_yes1
        jsr say
        lda ST_COUNT
        ldy #0
        jsr api_num
        lda #<s_yes2
        ldy #>s_yes2
        jsr say
        lda ST_MV
        ldy ST_MV+1
        jsr api_num
        jsr eol
        lda R_FL                ; a jackpot game: $200 for every letter found goes into the JackPot
        and #12
        cmp #4
        bne _c9
        ldx ST_COUNT
_cj     lda R_JP
        clc
        adc #200
        sta R_JP
        bcc _cj2
        inc R_JP+1
_cj2    dex
        bne _cj
        lda #<s_jadd
        ldy #>s_jadd
        jsr say2
_c9     jmp after_guess

f_vowel
        lda ST_PHASE
        beq _v0
        lda #<s_vfirst
        ldy #>s_vfirst
        jsr say
        jmp done
_v0     ldx #1
_v1     lda ST_LINE,x
        cmp #' '
        bne _v2
        inx
        jmp _v1
_v2     lda ST_LINE,x
        sta ST_LTR
        jsr is_vowel
        bcs _v3
        lda #<s_vowel
        ldy #>s_vowel
        jsr say
        jmp done
_v3     lda ST_FVS
        bne _v4                 ; a free vowel needs no money
        lda ST_CASH             ; $300 to buy a vowel (it costs $250)
        cmp #<(PRICE_VOWEL+50)
        lda ST_CASH+1
        sbc #>(PRICE_VOWEL+50)
        bcs _v4
        lda #<s_poor
        ldy #>s_poor
        jsr say
        jmp done
_v4     lda ST_LTR
        jsr guess
        bcc _v5
        lda #<s_dup
        ldy #>s_dup
        jsr say
        jmp done
_v5     lda ST_FVS
        bne _v6
        lda ST_CASH             ; a vowel is paid, right or wrong
        sec
        sbc #PRICE_VOWEL
        sta ST_CASH
        lda ST_CASH+1
        sbc #0
        sta ST_CASH+1
_v6     lda #0
        sta ST_FVS
        lda ST_COUNT
        bne _v7
        jsr say_no
        jmp after_guess
_v7     lda #<s_vyes1
        ldy #>s_vyes1
        jsr say
        lda ST_COUNT
        ldy #0
        jsr api_num
        lda #<s_vyes2
        ldy #>s_vyes2
        jsr say
        jmp after_guess

; after_guess: the cash letter, then solved when no letter is left hidden
after_guess
        lda R_FL
        and #1
        bne _ag1
        lda ST_LTR
        cmp R_CL
        bne _ag1
        lda R_FL
        ora #1
        sta R_FL
        lda #0                  ; ST_MV = amount * count
        sta ST_MV
        sta ST_MV+1
        ldx ST_COUNT
_ag0    beq _agm
        lda ST_MV
        clc
        adc R_CA
        sta ST_MV
        lda ST_MV+1
        adc R_CA+1
        sta ST_MV+1
        dex
        jmp _ag0
_agm    jsr add_mv
        lda #<s_cash
        ldy #>s_cash
        jsr say2
        lda ST_MV
        ldy ST_MV+1
        jsr api_num
        jsr eol
_ag1    jsr hidden_stats
        lda ST_T3
        bne _agx
        lda #1                  ; every letter is shown: the puzzle is solved
        sta ST_WL
        jsr win
_agx    jmp done

; ---------------------------------------------------------------- solve

f_pre
        lda ST_CASH+1
        bne _ok
        lda ST_CASH
        cmp #100
        bcs _ok
        lda ST_SPOT             ; below $100: one spin first (zero = 2 in the original)
        bne _ok
        lda #<s_need
        ldy #>s_need
        jsr say
        sec
        lda #1
        rts
_ok     clc
        lda #0
        rts

f_solve
        ldx #1
_s1     lda ST_LINE,x
        cmp #' '
        bne _s2
        inx
        jmp _s1
_s2     ldy #0
_s3     lda ST_CACHE,y
        beq _snm
        iny
        cmp #'|'
        bne _s3
_s4     lda ST_LINE,x
        cmp ST_CACHE,y
        bne _snm
        cmp #0
        beq _smatch
        inx
        iny
        jmp _s4
_snm    lda #0
        sta ST_PHASE
        lda #<s_wrong
        ldy #>s_wrong
        jsr say
        lda ST_JPTRY
        beq _snm2
        lda #0
        sta ST_JPTRY
        lda R_FL                ; the JackPot spot is taken off the wheel
        ora #8
        sta R_FL
        lda #<s_jgone
        ldy #>s_jgone
        jsr say2
_snm2   jmp done
_smatch lda #0
        sta ST_WL
        jsr win
        jmp done

; win: the cash of the round goes to the total, ST_WON tells the main part to pick the next puzzle
win     lda ST_JPTRY
        beq _wj
        lda #0
        sta ST_JPTRY
        lda ST_CASH             ; the JackPot comes on top of the round cash
        clc
        adc R_JP
        sta ST_CASH
        lda ST_CASH+1
        adc R_JP+1
        sta ST_CASH+1
_wj     lda ST_TOTAL
        clc
        adc ST_CASH
        sta ST_TOTAL
        lda ST_TOTAL+1
        adc ST_CASH+1
        sta ST_TOTAL+1
        bcc _w1
        inc ST_TOTAL3           ; 24 bit
_w1     lda ST_WL
        bne _w2
        lda #<s_win
        ldy #>s_win
        jsr say
        jmp _w3
_w2     lda #<s_win
        ldy #>s_win
        jsr say2
_w3     lda ST_CASH
        ldy ST_CASH+1
        jsr api_num
        jsr eol
        lda #1
        sta ST_WON
        rts

; ---------------------------------------------------------------- helpers

; modx: A mod X
modx    stx ST_T3
_m1     cmp ST_T3
        bcc _m2
        sbc ST_T3
        jmp _m1
_m2     rts

; times: ST_MV = ST_VAL * ST_COUNT
times   lda #0
        sta ST_MV
        sta ST_MV+1
        ldx ST_COUNT
_t1     beq _t2
        lda ST_MV
        clc
        adc ST_VAL
        sta ST_MV
        lda ST_MV+1
        adc ST_VAL+1
        sta ST_MV+1
        dex
        jmp _t1
_t2     rts

; add_mv: the round cash grows by ST_MV
add_mv  lda ST_CASH
        clc
        adc ST_MV
        sta ST_CASH
        lda ST_CASH+1
        adc ST_MV+1
        sta ST_CASH+1
        rts

; hidden_stats: ST_T2 = the letters and punctuation of the puzzle (no blanks), ST_T3 = the letters still hidden.
; C=1 when more than half of them are shown.
hidden_stats
        lda #0
        sta ST_T2
        sta ST_T3
        ldy #0
_h1     lda ST_CACHE,y
        beq _hx
        iny
        cmp #'|'
        bne _h1
_h2     lda ST_CACHE,y
        beq _hx
        cmp #' '
        beq _h4
        inc ST_T2
        cmp #'A'
        bcc _h4
        cmp #'Z'+1
        bcs _h4
        jsr letter_called
        bcs _h4
        inc ST_T3
_h4     iny
        bne _h2
_hx     lda ST_T2
        sec
        sbc ST_T3
        asl
        cmp ST_T2
        beq _hn
        bcc _hn
        sec
        rts
_hn     clc
        rts

; eol: a new line after a message that ended in a number (the ANSI board has none: the box is one line)
eol     lda ST_BRD
        bne _eo
        lda #<s_nl
        ldy #>s_nl
        jmp api_mci
_eo     rts

say_no                          ; "Sorry, no X in the puzzle."
        lda #<s_no1
        ldy #>s_no1
        jsr say
        lda ST_LTR
        jsr api_putc
        lda #<s_no2
        ldy #>s_no2
        jmp say

is_vowel
        cmp #'A'
        beq _yes
        cmp #'E'
        beq _yes
        cmp #'I'
        beq _yes
        cmp #'O'
        beq _yes
        cmp #'U'
        beq _yes
        clc
        rts
_yes    sec
        rts

letter_called
        sta ST_IDX
        txa
        pha
        tya
        pha
        lda ST_IDX
        sec
        sbc #'A'
        sta ST_IDX
        lsr
        lsr
        lsr
        tax
        lda ST_REC+3,x
        sta ST_TMPM
        lda ST_IDX
        and #7
        tay
        lda ST_TMPM
_lc1    cpy #0
        beq _lc2
        lsr
        dey
        bne _lc1
_lc2    and #1
        cmp #1
        pla
        tay
        pla
        tax
        rts

mark_letter
        sec
        sbc #'A'
        sta ST_IDX
        lsr
        lsr
        lsr
        tax
        lda ST_IDX
        and #7
        tay
        lda #1
_ml1    cpy #0
        beq _ml2
        asl
        dey
        bne _ml1
_ml2    ora ST_REC+3,x
        sta ST_REC+3,x
        rts

; guess: A = a letter. C=1 when it was called already. Else it is marked, ST_COUNT = how often it is in the puzzle, ST_LTR = it.
guess
        sta ST_LTR
        jsr letter_called
        bcs _gu_dup
        lda ST_LTR
        jsr mark_letter
        lda #0
        sta ST_COUNT
        ldy #0
_gu1    lda ST_CACHE,y
        beq _gu_ok
        iny
        cmp #'|'
        bne _gu1
_gu2    lda ST_CACHE,y
        beq _gu_ok
        cmp ST_LTR
        bne _gu3
        inc ST_COUNT
_gu3    iny
        bne _gu2
_gu_ok  clc
        rts
_gu_dup sec
        rts

; say: a message. The ANSI board puts it in the box (row 19), without the new line at its end. say2: the second line.
say     ldx ST_BRD
        bne say_box
        jmp api_mci

say2    ldx ST_BRD
        beq say
        pha
        tya
        pha
        lda #<s_r22
        ldy #>s_r22
        jsr api_print
        pla
        tay
        pla
        jmp say_box

say_box
        sta PTR
        sty PTR+1
        ldy #0
_sb1    lda (PTR),y
        sta PF_SCRATCH,y
        beq _sb2
        iny
        cpy #100
        bcc _sb1
        lda #0
        sta PF_SCRATCH,y
_sb2    cpy #3
        bcc _sb3
        lda PF_SCRATCH-3,y
        cmp #25
        bne _sb3
        lda PF_SCRATCH-2,y
        cmp #'n'
        bne _sb3
        lda PF_SCRATCH-1,y
        cmp #'1'
        bne _sb3
        lda #0
        sta PF_SCRATCH-3,y
_sb3    lda PF_SCRATCH
        beq _sb4
        lda #<PF_SCRATCH
        ldy #>PF_SCRATCH
        jmp api_mci
_sb4    rts

; ---------------------------------------------------------------- text

s_nl      .text 25, "n1", 0
s_r22     .text 27, "[22;3H"
          .fill 73, 32
          .text 27, "[22;3H", 0
s_gfirst  .text "Pick a consonant first", 25, "n1", 0
s_spun    .text 25, "C", "B", "You spin for $", 0
s_free    .text 25, "C", "A", "FREE SPIN! You hold ", 0
s_sur1    .text 25, "C", "B", "SURPRISE! A FREE SPIN. You hold ", 0
s_sur2    .text 25, "C", "B", "SURPRISE! A FREE vowel: press B", 25, "n1", 0
s_sur3    .text 25, "C", "B", "SURPRISE! You spin for $", 0
s_lose    .text 25, "C", "E", "LOSE A TURN! ", 0
s_bank    .text 25, "C", "9", "BANKRUPT! ", 0
s_useq    .text 25, "C", "F", "Use a FREE SPIN? [Yes] ", 0
s_used    .text 25, "C", "A", "You use a FREE SPIN", 25, "n1", 0
s_bank2   .text 25, "C", "9", "BANKRUPT! Your round cash is gone", 25, "n1", 0
s_lose2   .text 25, "C", "E", "Your turn is over", 25, "n1", 0
s_addw    .text 25, "C", "B", "We will now add $1000 to the Wheel!", 25, "n1", 0
s_consonly .text "Consonants only here (A E I O U are vowels)", 25, "n1", 0
s_dup     .text "That letter is already called", 25, "n1", 0
s_no1     .text 25, "C", "C", "Sorry, no ", 0
s_no2     .text " in the puzzle", 25, "n1", 0
s_yes1    .text 25, "C", "A", "Yes! There are ", 0
s_yes2    .text " of them: $", 0
s_vyes1   .text 25, "C", "A", "Yes, there are ", 0
s_vyes2   .text " of them", 25, "n1", 0
s_vfirst  .text "Pick a consonant first", 25, "n1", 0
s_vowel   .text "Pick a vowel: B A (A E I O U)", 25, "n1", 0
s_poor    .text "You need $300 of round cash for a vowel", 25, "n1", 0
s_cash    .text 25, "C", "B", "*BEEP* CASH LETTER! You earn $", 0
s_need    .text "You need $100 to solve: spin first", 25, "n1", 0
s_jack    .text 25, "C", "B", "JACKPOT! Solve the puzzle and win it, $", 0
s_jadd    .text 25, "C", "B", "$200 a letter was added to the JackPot", 25, "n1", 0
s_jgone   .text 25, "C", "9", "The JackPot spot has been REMOVED from the wheel!", 25, "n1", 0
s_use     .text 25, "C", "A", "You use $300 of your previous funds", 25, "n1", 0
s_nouse   .text "No previous funds to use now", 25, "n1", 0
s_wrong   .text "Not it. Your turn is over.", 25, "n1", 0
s_win     .text 25, "C", "A", "SOLVED! You win $", 0
