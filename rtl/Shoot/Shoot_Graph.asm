; =========================================================================
; === PC-G850 Graphics run-time library (Slim for Shoot) ==================
; =========================================================================


; =====================================================================
; g850_draw
; =====================================================================
g850_draw:
        call __load_rect_args
        ld   a, (__dr_x2)
        ld   hl, __dr_x1
        sub  (hl)
        jr   nc, __opt3_dx_pos
        neg
        ld   (__dr_dx), a
        ld   a, -1
        ld   (__dr_step_x), a
        jr   __opt3_dx_done
__opt3_dx_pos:
        ld   (__dr_dx), a
        ld   a, 1
        ld   (__dr_step_x), a
__opt3_dx_done:
        ld   a, (__dr_y2)
        ld   hl, __dr_y1
        sub  (hl)
        jr   nc, __opt3_dy_pos
        neg
        ld   (__dr_dy), a
        ld   a, -1
        ld   (__dr_step_y), a
        jr   __opt3_dy_done
__opt3_dy_pos:
        ld   (__dr_dy), a
        ld   a, 1
        ld   (__dr_step_y), a
__opt3_dy_done:
        ld   a, (__dr_dx)
        ld   hl, __dr_dy
        cp   (hl)
        jr   c, __opt3_y_major
__opt3_x_major:
        ld   a, (__dr_dx)
        srl  a
        ld   (__dr_err), a
__opt3_x_loop:
        ld   a, (__dr_x1)
        ld   l, a
        ld   a, (__dr_y1)
        ld   e, a
        ld   a, (__dr_color)
        ld   c, a
        call g850_plot
        ld   a, (__dr_x1)
        ld   hl, __dr_x2
        cp   (hl)
        jp   z, __exit_2args
        ld   hl, __dr_step_x
        add  a, (hl)
        ld   (__dr_x1), a
        ld   a, (__dr_err)
        ld   hl, __dr_dy
        sub  (hl)
        jr   nc, __opt3_x_loop_save
        ld   b, a
        ld   a, (__dr_y1)
        ld   hl, __dr_step_y
        add  a, (hl)
        ld   (__dr_y1), a
        ld   a, b
        ld   hl, __dr_dx
        add  a, (hl)
__opt3_x_loop_save:
        ld   (__dr_err), a
        jr   __opt3_x_loop
__opt3_y_major:
        ld   a, (__dr_dy)
        srl  a
        ld   (__dr_err), a
__opt3_y_loop:
        ld   a, (__dr_x1)
        ld   l, a
        ld   a, (__dr_y1)
        ld   e, a
        ld   a, (__dr_color)
        ld   c, a
        call g850_plot
        ld   a, (__dr_y1)
        ld   hl, __dr_y2
        cp   (hl)
        jp   z, __exit_2args
        ld   hl, __dr_step_y
        add  a, (hl)
        ld   (__dr_y1), a
        ld   a, (__dr_err)
        ld   hl, __dr_dx
        sub  (hl)
        jr   nc, __opt3_y_loop_save
        ld   b, a
        ld   a, (__dr_x1)
        ld   hl, __dr_step_x
        add  a, (hl)
        ld   (__dr_x1), a
        ld   a, b
        ld   hl, __dr_dy
        add  a, (hl)
__opt3_y_loop_save:
        ld   (__dr_err), a
        jr   __opt3_y_loop

; =====================================================================
; g850_fillbox
; =====================================================================
g850_fillbox:
        call __load_rect_args
        call __sort_coords
        ld   a, (__fb_color)
        or   a
        jr   z, __fb_col_done
        ld   a, 0FFh
__fb_col_done:
        ld   (__fb_col_byte), a
        call __setup_fill_masks
__fb_x_loop:
        call __fill_column
        ld   a, (__fb_cur_x)
        ld   hl, __fb_x2
        cp   (hl)
        jp   z, __exit_2args
        inc  a
        ld   (__fb_cur_x), a
        jr   __fb_x_loop

; =====================================================================
; g850_fillscreen
; =====================================================================
g850_fillscreen:
        ld   a, l
        neg
        ld   hl, __vram
        ld   (hl), a
        ld   de, __vram+1
        ld   bc, 863
        ldir
        ret

; =====================================================================
; g850_plot
; =====================================================================
g850_plot:
        ld   a, c
        ld   (__px_color), a
        call __prep_vram_and_mask
        ld   a, (__px_color)
        or   a
        jr   z, __do_preset
__do_pset:
        ld   a, (__px_mask)
        or   (hl)
        ld   (hl), a
        ret
__do_preset:
        ld   a, (__px_mask)
        cpl
        and  (hl)
        ld   (hl), a
        ret

; =====================================================================
; g850_putsprite (8x8)
; =====================================================================
g850_putsprite:
        ld   a, l
        add  a, 7
        cp   151
        ret  nc
        ld   a, e
        add  a, 7
        cp   55
        ret  nc
        ld   a, l
        ld   (__ps_x), a
        ld   a, e
        ld   (__ps_y), a
        ld   a, c
        ld   (__ps_use_mask), a
        ld   b, 8
        ld   hl, (__current_pattern_ptr)
        ld   (__ps_pat_ptr), hl
        ld   hl, (__mask_pattern_ptr)
        ld   (__ps_mask_ptr), hl
__ps_col_loop:
        push bc
        ld   a, (__ps_x)
        cp   144
        jp   nc, __ps_next_col
        ld   a, (__ps_y)
        ld   c, a
        and  7
        ld   b, a
        ld   a, c
        sra  a
        sra  a
        sra  a
        ld   (__ps_page), a
        ld   hl, (__ps_mask_ptr)
        ld   a, (hl)
        ld   hl, (__ps_pat_ptr)
        ld   e, (hl)
        cpl
        ld   l, a
        ld   h, 0
        push hl
        ld   l, e
        ld   h, 0
        ld   a, b
        or   a
        jr   z, __ps_shift_done
__ps_shift_loop:
        add  hl, hl
        ex   (sp), hl
        add  hl, hl
        ex   (sp), hl
        djnz __ps_shift_loop
__ps_shift_done:
        ld   (__ps_data_l), hl
        pop  de
        ld   a, e
        cpl
        ld   (__ps_mask_l), a
        ld   a, d
        cpl
        ld   (__ps_mask_h), a
        ld   a, (__ps_page)
        cp   6
        jr   nc, __ps_draw_page2
        ld   a, (__ps_x)
        ld   c, a
        ld   a, (__ps_page)
        call __calc_vram_addr
        ld   a, (__ps_use_mask)
        or   a
        jr   z, __ps_draw_p1_nomask
        ld   a, (__ps_mask_l)
        and  (hl)
        ld   d, a
        ld   a, (__ps_data_l)
        or   d
        ld   (hl), a
        jr   __ps_draw_page2
__ps_draw_p1_nomask:
        ld   a, (__ps_data_l)
        or   (hl)
        ld   (hl), a
__ps_draw_page2:
        ld   a, (__ps_page)
        inc  a
        cp   6
        jr   nc, __ps_next_col
        ld   a, (__ps_x)
        ld   c, a
        ld   a, (__ps_page)
        inc  a
        call __calc_vram_addr
        ld   a, (__ps_use_mask)
        or   a
        jr   z, __ps_draw_p2_nomask
        ld   a, (__ps_mask_h)
        and  (hl)
        ld   d, a
        ld   a, (__ps_data_h)
        or   d
        ld   (hl), a
        jr   __ps_next_col
__ps_draw_p2_nomask:
        ld   a, (__ps_data_h)
        or   (hl)
        ld   (hl), a
__ps_next_col:
        ld   hl, (__ps_pat_ptr)
        inc  hl
        ld   (__ps_pat_ptr), hl
        ld   hl, (__ps_mask_ptr)
        inc  hl
        ld   (__ps_mask_ptr), hl
        ld   a, (__ps_x)
        inc  a
        ld   (__ps_x), a
        pop  bc
        dec  b
        jp   nz, __ps_col_loop
        ret

; =====================================================================
; g850_repaintlcd (with Start Line = 0 reset)
; =====================================================================
g850_repaintlcd:
        ld   a, 40h
        out  (40h), a
        ld   c, 0B0h
        ld   hl, __vram
__rpl_page_loop:
        ld   a, c
        out  (40h), a
        xor  a
        out  (40h), a
        ld   a, 10h
        out  (40h), a
        ld   b, 144
        ld   d, c
        ld   c, 41h
__rpl_lcd_loop:
        outi
        jr   nz, __rpl_lcd_loop
        ld   c, d
        inc  c
        ld   a, c
        cp   0B6h
        jr   nz, __rpl_page_loop
        ret

; =====================================================================
; g850_updatelcd
; =====================================================================
g850_updatelcd:
        push ix
        ld   ix, 2
        add  ix, sp
        ld   a, (ix+2)
        call __upd_clip_x
        ld   (__upd_x1), a
        ld   a, l
        call __upd_clip_y
        ld   (__upd_y1), a
        ld   a, e
        call __upd_clip_x
        ld   (__upd_x2), a
        ld   a, c
        call __upd_clip_y
        ld   (__upd_y2), a
        pop  ix
        call __sort_coords
        ld   a, (__upd_y1)
        srl  a
        srl  a
        srl  a
        ld   (__upd_p1), a
        ld   a, (__upd_y2)
        srl  a
        srl  a
        srl  a
        ld   (__upd_p2), a
        ld   a, (__upd_p1)
        ld   (__upd_cur_p), a
__upd_page_loop:
        ld   a, (__upd_cur_p)
        or   0B0h
        out  (40h), a
        ld   a, (__upd_x1)
        and  0Fh
        out  (40h), a
        ld   a, (__upd_x1)
        srl  a
        srl  a
        srl  a
        srl  a
        or   10h
        out  (40h), a
        ld   a, (__upd_x1)
        ld   c, a
        ld   a, (__upd_cur_p)
        call __calc_vram_addr
        ld   a, (__upd_x1)
        ld   b, a
        ld   a, (__upd_x2)
        sub  b
        inc  a
        ld   b, a
        ld   c, 41h
__upd_lcd_loop:
        outi
        jr   nz, __upd_lcd_loop
        ld   a, (__upd_cur_p)
        ld   b, a
        ld   a, (__upd_p2)
        cp   b
        jp   z, __exit_1arg
        inc  b
        ld   a, b
        ld   (__upd_cur_p), a
        jr   __upd_page_loop
__upd_clip_x:
        cp   192
        jr   c, __clip_x_pos
        xor  a
        ret
__clip_x_pos:
        cp   144
        ret  c
        ld   a, 143
        ret
__upd_clip_y:
        cp   192
        jr   c, __clip_y_pos
        xor  a
        ret
__clip_y_pos:
        cp   48
        ret  c
        ld   a, 47
        ret

; =====================================================================
; g850_set_pattern_addr
; =====================================================================
g850_set_pattern_addr:
        ld   (__current_pattern_ptr), hl
        ret

; =====================================================================
; Misc Routines
; =====================================================================
__load_rect_args:
        push ix
        ld   ix, 4
        add  ix, sp
        ld   a, (ix+4)
        ld   (__gr_scratchpad+0), a
        ld   a, (ix+2)
        ld   (__gr_scratchpad+1), a
        ld   a, l
        ld   (__gr_scratchpad+2), a
        ld   a, e
        ld   (__gr_scratchpad+3), a
        ld   a, c
        ld   (__gr_scratchpad+4), a
        pop  ix
        ret

__sort_coords:
        ld   a, (__gr_scratchpad+0)
        ld   hl, __gr_scratchpad+2
        cp   (hl)
        jr   c, __sc_skip_x
        jr   z, __sc_skip_x
        ld   b, (hl)
        ld   (hl), a
        ld   a, b
        ld   (__gr_scratchpad+0), a
__sc_skip_x:
        ld   a, (__gr_scratchpad+1)
        ld   hl, __gr_scratchpad+3
        cp   (hl)
        jr   c, __sc_skip_y
        jr   z, __sc_skip_y
        ld   b, (hl)
        ld   (hl), a
        ld   a, b
        ld   (__gr_scratchpad+1), a
__sc_skip_y:
        ret

__calc_vram_addr:
        add  a, a
        ld   e, a
        ld   d, 0
        ld   hl, __page_offset_tbl
        add  hl, de
        ld   e, (hl)
        inc  hl
        ld   d, (hl)
        ld   l, c
        ld   h, 0
        add  hl, de
        ret

__exit_2args:
        pop  hl
        pop  bc
        pop  bc
        jp   (hl)

__exit_1arg:
        pop  hl
        pop  bc
        jp   (hl)

__setup_fill_masks:
        ld   a, (__gr_scratchpad+0)
        ld   (__gr_scratchpad+5), a
        ld   a, (__gr_scratchpad+1)
        srl  a
        srl  a
        srl  a
        ld   (__gr_scratchpad+7), a
        ld   a, (__gr_scratchpad+3)
        srl  a
        srl  a
        srl  a
        ld   (__gr_scratchpad+8), a
        ld   a, (__gr_scratchpad+1)
        and  7
        ld   e, a
        ld   d, 0
        ld   hl, __fp_top_mask_tbl
        add  hl, de
        ld   a, (hl)
        ld   (__gr_scratchpad+9), a
        ld   a, (__gr_scratchpad+3)
        and  7
        ld   e, a
        ld   d, 0
        ld   hl, __fp_bot_mask_tbl
        add  hl, de
        ld   a, (hl)
        ld   (__gr_scratchpad+10), a
        ret

__fill_column:
        ld   a, (__gr_scratchpad+7)
        ld   hl, __gr_scratchpad+8
        cp   (hl)
        jr   nz, __fc_multi_page
__fc_single_page:
        ld   a, (__gr_scratchpad+9)
        ld   hl, __gr_scratchpad+10
        and  (hl)
        ld   b, a
        ld   a, (__gr_scratchpad+5)
        ld   c, a
        ld   a, (__gr_scratchpad+7)
        call __calc_vram_addr
        ld   a, b
        cpl
        and  (hl)
        ld   e, a
        ld   a, (__gr_scratchpad+6)
        and  b
        or   e
        ld   (hl), a
        ret
__fc_multi_page:
        ld   a, (__gr_scratchpad+5)
        ld   c, a
        ld   a, (__gr_scratchpad+7)
        call __calc_vram_addr
        ld   a, (__gr_scratchpad+9)
        ld   d, a
        cpl
        and  (hl)
        ld   e, a
        ld   a, (__gr_scratchpad+6)
        and  d
        or   e
        ld   (hl), a
        ld   a, (__gr_scratchpad+7)
        inc  a
        ld   b, a
        ld   a, (__gr_scratchpad+8)
        cp   b
        jr   z, __fc_bottom_page
__fc_mid_loop:
        ld   de, 144
        add  hl, de
        ld   a, (__gr_scratchpad+6)
        ld   (hl), a
        inc  b
        ld   a, (__gr_scratchpad+8)
        cp   b
        jr   nz, __fc_mid_loop
__fc_bottom_page:
        ld   a, (__gr_scratchpad+5)
        ld   c, a
        ld   a, (__gr_scratchpad+8)
        call __calc_vram_addr
        ld   a, (__gr_scratchpad+10)
        ld   d, a
        cpl
        and  (hl)
        ld   e, a
        ld   a, (__gr_scratchpad+6)
        and  d
        or   e
        ld   (hl), a
        ret

__prep_vram_and_mask:
        ld   c, l
        ld   b, e
        ld   a, b
        and  7
        ld   l, a
        ld   h, 0
        ld   de, __mask_table
        add  hl, de
        ld   a, (hl)
        ld   (__px_mask), a
        ld   a, b
        srl  a
        srl  a
        srl  a
        jp   __calc_vram_addr

; =====================================================================
; Shared Scratchpad
; =====================================================================
__gr_scratchpad: .ds 11

__dr_x1      equ __gr_scratchpad + 0
__dr_y1      equ __gr_scratchpad + 1
__dr_x2      equ __gr_scratchpad + 2
__dr_y2      equ __gr_scratchpad + 3
__dr_color   equ __gr_scratchpad + 4
__dr_dx      equ __gr_scratchpad + 5
__dr_dy      equ __gr_scratchpad + 6
__dr_step_x  equ __gr_scratchpad + 7
__dr_step_y  equ __gr_scratchpad + 8
__dr_err     equ __gr_scratchpad + 9

__fb_color   equ __gr_scratchpad + 4
__fb_cur_x   equ __gr_scratchpad + 5
__fb_col_byte equ __gr_scratchpad + 6
__fb_x2      equ __gr_scratchpad + 2

__ps_x       equ __gr_scratchpad + 0
__ps_y       equ __gr_scratchpad + 1
__ps_page    equ __gr_scratchpad + 2
__ps_data_l  equ __gr_scratchpad + 3
__ps_data_h  equ __gr_scratchpad + 4
__ps_pat_ptr equ __gr_scratchpad + 5
__ps_mask_l  equ __gr_scratchpad + 7
__ps_mask_h  equ __gr_scratchpad + 8
__ps_mask_ptr equ __gr_scratchpad + 9

__upd_x1     equ __gr_scratchpad + 0
__upd_y1     equ __gr_scratchpad + 1
__upd_x2     equ __gr_scratchpad + 2
__upd_y2     equ __gr_scratchpad + 3
__upd_p1     equ __gr_scratchpad + 4
__upd_p2     equ __gr_scratchpad + 5
__upd_cur_p  equ __gr_scratchpad + 6

; =====================================================================
; Local Scratchpad
; =====================================================================
__px_color:     .db 0
__px_mask:      .db 0
__ps_use_mask:  .ds 1
__mask_table:   .db 001h, 002h, 004h, 008h, 010h, 020h, 040h, 080h
__page_offset_tbl:
                .dw __vram + 0
                .dw __vram + 144
                .dw __vram + 288
                .dw __vram + 432
                .dw __vram + 576
                .dw __vram + 720
__current_pattern_ptr: .dw __current_pattern
__mask_pattern_ptr:    .dw __mask_pattern
__current_pattern:     .db 0FFh, 0FFh, 0FFh, 0FFh, 0FFh, 0FFh, 0FFh, 0FFh
__mask_pattern:        .db 0FFh, 0FFh, 0FFh, 0FFh, 0FFh, 0FFh, 0FFh, 0FFh
__fp_top_mask_tbl: .db 0FFh, 0FEh, 0FCh, 0F8h, 0F0h, 0E0h, 0C0h, 080h
__fp_bot_mask_tbl: .db 001h, 003h, 007h, 00Fh, 01Fh, 03Fh, 07Fh, 0FFh
__vram:         .ds 864