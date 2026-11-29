; ============================================================
[org 0x100]

; colour numbers (0-15) default VGA colours
BLACK   equ 0
RED     equ 4
LGRAY   equ 7
DGRAY   equ 8
GREEN   equ 10
YELLOW  equ 14
WHITE   equ 15
; custom colours
ORANGE    equ 16
SKY1      equ 20
SKY2      equ 21
SKY3      equ 22
SKY4      equ 23
GRASS1    equ 24
GRASS2    equ 25
TREES     equ 26
ROAD      equ 27
DASH      equ 29
DASH_LT   equ 30
DASH_DK   equ 31
CBLUE     equ 32
CCYAN     equ 33
FUELG     equ 34
FUELG2    equ 35
DIGIT     equ 36
CLOUD     equ 37
ROAD_DK   equ 38


ROADBASE equ 12	  ; initial width of road (smaller)
HORIZON equ 84    ; total sky rows & road start at row 84 
DASHTOP equ 168		; dashboard starts / road end at row 167

;=====PHASE 2 constants
KEYC       equ 255
MAXSPEED   equ 120
ACCEL      equ 2
BRAKE      equ 4
MAXREV     equ 10
CARSPEED   equ 25 
CRASH_PEN  equ 50
CRASH_TICKS equ 14
LEVEL_M    equ 1000
TIME_PX    equ 118
TIME_DIV   equ 14
TIME_MAX   equ TIME_PX*TIME_DIV
FUEL_MAX   equ 60*256
LOW_FUEL   equ 15
LATSTEP    equ 2
NCARS      equ 4
SPACING    equ 40*128
ZHIT       equ 8*128
ZPASS      equ 3*128
PATLEN     equ 9 

;=====PHASE 3 constants
PARK_MAXSPEED equ 15            ; speed limit in the parking lot (km/h)
PARK_SCORE equ 200              ; start score of the parking level
BAYC       equ 2                ; colour of the bay (default dark green)
NOBS       equ 5                ; 3 parked cars + 2 cones
LOT_FAR    equ 8                ; rows of grass left above the lot
BAY_NEAR   equ 14*128           ; bay starts 14 m from the start
BAY_FAR    equ 21*128           ; bay ends 21 m from the start
PB_LO      equ 16*128           ; the car centre must stop between these two
PB_HI      equ 19*128           ; positions to be fully inside the bay

start:
        mov  ax, 0013h			; set vga 13h mode
        int  10h
		
        mov  ax, 0A000h
        mov  es, ax
        cld

        call set_palette
        call init_phase2
        call install_kbd        ; PHASE 3: the keyboard stays hooked for the menu and both levels

menu:
        call draw_menu
        call present
        mov  byte [lastkey], 0
.wait:  mov  al, [lastkey]
        cmp  al, 02h            ; key 1 = highway
        je   .highway
        cmp  al, 03h            ; key 2 = parking
        je   .parking
        cmp  al, 01h            ; Esc = leave the game
        jne  .wait
        jmp  .quit
.highway:
        mov  byte [mode], 0
        mov  word [msg_sub], s_win2
        call reset_level
        call highway_level
        jmp  menu               ; after a level ends the menu comes back
.parking:
        mov  byte [mode], 1
        mov  word [msg_sub], s_pwin2
        call reset_level
        call reset_park
        call highway_level      ; same loop, update_game and render_scene check [mode]
        jmp  menu
.quit:  call remove_kbd

        mov  ax, 0003h   ; switch back to standard text mode
        int  10h
		
        mov  ax, 4C00h
        int  21h



;===================================================

hline:
        push bx
        push si
        cmp  dx, 200
        jae  .done
        or   bx, bx
        jns  .lok
        add  si, bx
        xor  bx, bx
.lok:   push cx
        mov  cx, 320
        sub  cx, bx
        cmp  si, cx
        jle  .rok
        mov  si, cx
.rok:   pop  cx
        cmp  si, 0
        jle  .done
        call hline_raw
.done:  pop  si
        pop  bx
        ret

hline_raw:	; draw one horizontal line

        push cx			; bx = col x
        push di			; dx = row y
        mov  di, dx		; si = length of line
						; al = color to print on that line
        
		
		shl  di, 8    ; row*360 is done by doing   shl 8+ shl4 = [multiply by 16] + [multiply by 2]
        mov  cx, dx
		
        shl  cx, 6
        add  di, cx  
		
        add  di, bx   ; add cols
					 
        mov  cx, si   
        rep  stosb
        pop  di
        pop  cx
        ret

;===============================================================
fill_rect:   ; draw a filled rectangle
        jcxz .exit

.row:   call hline        ; al = colour
        inc  dx				; bx = starting col x
        loop .row			; dx = starting row y
.exit:  ret                 ; si = width of rect
							; cx = height of rect
							
							
;=======================================================
plot_pixel:    ; draw a single pixel (in a single cell)

        cmp  cx, 320		; al= colour
        jae  .out			; cx = cols x
        cmp  dx, 200  		; dx = row y
        jae  .out
		
        push di
        push bx
		
        mov  di, dx    ; di = rows*360 + cols
        shl  di, 8
        mov  bx, dx
        shl  bx, 6
        add  di, bx
        add  di, cx
        mov  [es:di], al
        pop  bx
        pop  di
		
.out:   ret

;=================================================
draw_digit:
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        mov  [dg_x], bx
        mov  [dg_y], dx
        mov  [dg_c], ah
        xor  ah, ah
        mov  si, ax
        mov  al, [seg_masks+si] ; which segments this digit uses
        mov  [dg_m], al
        mov  si, seg_rects
        mov  di, 7              ; 7 segments
.seg:
        shr  byte [dg_m], 1     ; lowest bit into carry
        jnc  .next              ; segment is off
        mov  bx, [dg_x]
        xor  ah, ah
        mov  al, [si]           ; x cols
        add  bx, ax
        mov  dx, [dg_y]
        mov  al, [si+1]        ; y rows
        add  dx, ax
        mov  al, [si+3]         ; height
        mov  cx, ax
        mov  al, [si+2]        ; width
        push si
        mov  si, ax
        mov  al, [dg_c]
        call fill_rect
        pop  si
.next:  
		add  si, 4
        dec  di
        jnz  .seg
        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        ret

;===============================================
print_at:
        mov  ah, 2              ; set cursor position
        call set_cursor
.next:  lodsb                   ; al = next cahr
        cmp  al, 0
        je   .done
        call put_char
        jmp  .next
.done:  ret
		
;================================================
set_palette:   ; create custom colours

        mov  si, pal_table
		
        mov  cx, (pal_end - pal_table) / 4  ; as each colour is 4 bytes  cx= 19

.next:  mov  dx, 3C8h   ; port 3C8h selects which palette colour to chaange
        lodsb
        out  dx, al
		
        inc  dx     ; 3C8h+1 = 3C9h port recieves RGB intensity
		
        ; sending rgb values
		lodsb
        out  dx, al
        lodsb
        out  dx, al
        lodsb
        out  dx, al
		
        loop .next
        ret

;============================================================
draw_background:         ; 84 sky + 84 grass + 32 dashboard = 200 rows
        xor  di, di

; sky
        mov  al, SKY1   	; al=sky colour 1
        mov  bp, 4  		; 4 colour shades
		
.sky:   ; first 21*4 = 84 rows
		mov  cx, 21*320		; each shade goes for 21 rows
        rep  stosb
        inc  al			; next shade
        dec  bp
        jnz  .sky

; grass
        mov  si, grass_bands
        mov  bp, 6             ; 6 grass sections
        mov  bl, GRASS1     ; section 1 colour
.grass: 
		lodsw     ; ax= height of that section(no of rows)
        mov  cx, 320        
        mul  cx      ; height*320
        mov  cx, ax
		
        mov  al, bl    ; al= section colour
        rep  stosb
        
		xor  bl, GRASS1 ^ GRASS2    ; alternating colour change bw 2 grass shades
									; ^ = bitwise xor
		dec  bp
        jnz  .grass

; dashboard:            rows 168-199
        mov  al, DASH
        mov  cx, 32*320   ; 32 rows of dashboard
        rep  stosb
        ret

;========================================================
draw_trees:
        mov  si, tree_h    ; height of each tree
        xor  bx, bx
        mov  bp, 20      ; 20 cols 
.t:     
		lodsb
        xor  ah, ah
        mov  cx, ax
        mov  dx, HORIZON
        sub  dx, ax
        push si
        mov  si, 16
        mov  al, TREES
        call fill_rect
        pop  si
        add  bx, 16
        dec  bp
        jnz  .t
        ret


;=======================================================
draw_cloud:
        push bx					; bx= cols x
        push dx					; dx = rows y
        
		mov  al, CLOUD
        add  bx, 8
        mov  si, 12
        mov  cx, 3           ; 3 bars
        call fill_rect
        pop  dx
        pop  bx
        push bx
        push dx
        add  bx, 3
        add  dx, 3
        mov  si, 22
        mov  cx, 3
        call fill_rect
        pop  dx
        pop  bx
        add  dx, 6
        mov  si, 28
        mov  cx, 3
        call fill_rect
        ret

draw_clouds:
        mov  bx, 60
        mov  dx, 26
        call draw_cloud
        mov  bx, 205
        mov  dx, 22
        call draw_cloud
        mov  bx, 262
        mov  dx, 48
        call draw_cloud
        mov  bx, 120
        mov  dx, 50
        call draw_cloud
        ret
;========================================================

draw_road:   ; strats at row 84 ends at row 167

        mov  dx, HORIZON ; 84
.row:
        mov  ax, dx
        sub  ax, HORIZON
        mov  [dyv], ax      ; dyv = count how much far the current row is from starting row 84
        
		; width
		mov  bx, ax
        shr  bx, 1
        mov  si, ax
        shr  si, 2
        add  ax, bx
        add  ax, si
        add  ax, ROADBASE
        mov  [rw], ax

        push dx
        mov  bx, 8
        sub  bx, [lat]
        mov  ax, [rw]
        imul bx
        mov  bx, 12
        idiv bx
        add  ax, 160
        mov  [road_cx], ax
        pop  dx

        mov  ax, [dyv]
        shr  ax, 5
        inc  ax
        mov  [thk], ax

        ; road inner body
        mov  al, ROAD
        mov  bx, [road_cx]
        sub  bx, [rw]
        mov  si, [rw]
        shl  si, 1
        inc  si
        call hline

        ; white edge lines left, right
        mov  bx, [road_cx]
        sub  bx, [rw]
        mov  si, [thk]
        mov  al, WHITE
        call hline
        mov  bx, [road_cx]
        add  bx, [rw]
        sub  bx, [thk]
        inc  bx
        mov  si, [thk]
        mov  al, WHITE
        call hline

        ; lane dividers
        mov  ax, [dyv]
        cmp  ax, 28
        jae  .persp
        test al, 2
        jnz  .skip
        jmp  .lane
.persp:
        mov  bx, ax
        push dx
        mov  ax, 8192
        xor  dx, dx
        div  bx
        pop  dx
        mov  bx, [scroll]
        mov  cl, 8
        shr  bx, cl
        add  ax, bx
        test ax, 16
        jnz  .skip
.lane:
        mov  ax, [rw]
        mov  bl, 3
        div  bl
        xor  ah, ah
        mov  [lw], ax
        mov  bx, [road_cx]
        sub  bx, [lw]
        mov  si, [thk]
        mov  al, WHITE
        call hline
        mov  bx, [road_cx]
        add  bx, [lw]
        mov  si, [thk]
        mov  al, WHITE
        call hline
.skip:
        inc  dx
        cmp  dx, DASHTOP
        jb   .row
        ret

;=============================================
draw_cars:
        call place_cars
        mov  di, cars
        mov  bp, [nvis]
        test bp, bp
        jz   .done
.next:
        mov  ax, [di]
        mov  [car_x], ax
        mov  ax, [di+2]
        mov  [car_y], ax
        mov  ax, [di+4]
        mov  [car_w], ax
        mov  ax, [di+6]
        mov  [car_h], ax
        mov  ax, [di+8]
        mov  [car_c], ax
        call draw_one_car
        add  di, 10
        dec  bp
        jnz  .next
.done:  ret

;============================================
draw_one_car:
        mov  ax, [car_h]
        xor  dx, dx
        mov  bx, 3
        div  bx
        mov  [car_t], ax

        ; shadow on the road
        mov  al, ROAD_DK
        mov  bx, [car_x]
        dec  bx
        mov  dx, [car_y]
        add  dx, [car_h]
        mov  si, [car_w]
        add  si, 2
        mov  cx, 2
        call fill_rect

        ; lower body
        mov  al, [car_c]
        mov  bx, [car_x]
        mov  dx, [car_y]
        add  dx, [car_t]
        mov  si, [car_w]
        mov  cx, [car_h]
        sub  cx, [car_t]
        call fill_rect

        ; cabin (roof part)
        mov  al, [car_c]
        mov  bx, [car_x]
        add  bx, 2
        mov  dx, [car_y]
        mov  si, [car_w]
        sub  si, 4
        mov  cx, [car_t]
        inc  cx
        call fill_rect

        ; rear window (black)
        mov  al, BLACK
        mov  bx, [car_x]
        add  bx, 3
        mov  dx, [car_y]
        inc  dx
        mov  si, [car_w]
        sub  si, 6
        mov  cx, [car_t]
        dec  cx
        call fill_rect

        ; left tail light (red)
        mov  al, RED
        mov  bx, [car_x]
        mov  dx, [car_y]
        add  dx, [car_t]
        inc  dx
        mov  si, 3
        mov  cx, 2
        call fill_rect

        ; right tail light (red)
        mov  al, RED
        mov  bx, [car_x]
        add  bx, [car_w]
        sub  bx, 3
        mov  dx, [car_y]
        add  dx, [car_t]
        inc  dx
        mov  si, 3
        mov  cx, 2
        call fill_rect

        ; left tyre
        mov  al, DGRAY
        mov  bx, [car_x]
        inc  bx
        mov  dx, [car_y]
        add  dx, [car_h]
        mov  si, 2
        mov  cx, 1
        call fill_rect

        ; right tyre
        mov  al, DGRAY
        mov  bx, [car_x]
        add  bx, [car_w]
        sub  bx, 3
        mov  dx, [car_y]
        add  dx, [car_h]
        mov  si, 2
        mov  cx, 1
        call fill_rect

        ret
		
		
;======================================================================
draw_bonnet:
        xor  cx, cx             ; cx = x
.col:
        mov  ax, cx
        sub  ax, 160
        jns  .pos
        neg  ax               
.pos:
        mul  ax                
        mov  bx, 1280
        div  bx                
        add  ax, 148            ; top row
        cmp  ax, DASHTOP
        jb   .ok
        mov  ax, DASHTOP-1
.ok:    mov  di, ax
        shl  di, 8
        mov  bx, ax
        shl  bx, 6
        add  di, bx
        add  di, cx            
        mov  bx, DASHTOP
        sub  bx, ax            
.row:
        mov  byte [es:di], ORANGE
        add  di, 320            ; next row down
        dec  bx
        jnz  .row
        inc  cx
        cmp  cx, 320
        jb   .col
        ret

;==================================================
; 4 dashboard line
draw_vents:
        mov  dx, 176
        mov  bp, 4
.v:     mov  al, DASH_LT
        mov  bx, 12
        mov  si, 56
        call hline
        add  dx, 5
        dec  bp
        jnz  .v
        ret

;=================================================
draw_hud_panel:
        mov  al, DASH_DK
        xor  bx, bx
        xor  dx, dx
        mov  si, 172
        mov  cx, 17
        call fill_rect
        mov  al, DASH_LT    
        xor  bx, bx
        mov  dx, 17
        mov  si, 172
        call hline
        ret

;===================================================
draw_time_bar:
        call calc_time
        mov  al, DGRAY          ; frame
        mov  bx, 7
        mov  dx, 21
        mov  si, 8
        mov  cx, 120
        call fill_rect
        mov  al, BLACK          ; empty part
        mov  bx, 8
        mov  dx, 22
        mov  si, 6
        mov  cx, 118
        call fill_rect
        mov  al, RED            ; 2/3 of the bar is still full
        mov  bx, 8
        mov  dx, 140
        sub  dx, [tpx]
        mov  si, 6
        mov  cx, [tpx]
        call fill_rect
        cmp  word [tpx], 0
        je   .nomark
        mov  al, WHITE          ;  marker at the top of the red part
        mov  bx, 7
        mov  dx, 139
        sub  dx, [tpx]
        mov  si, 8
        mov  cx, 1
        call fill_rect
.nomark:
        ret

;====================================================
draw_speed_box:
        call calc_speed_digits
        mov  al, LGRAY          ; border
        mov  bx, 92
        mov  dx, 172
        mov  si, 72
        mov  cx, 20
        call fill_rect
        mov  al, BLACK          ; inside
        mov  bx, 93
        mov  dx, 173
        mov  si, 70
        mov  cx, 18
        call fill_rect

        mov  al, [sp_h]         ; "078"
        mov  ah, DIGIT
        mov  bx, 108
        mov  dx, 174
        call draw_digit
        mov  al, [sp_t]
        mov  ah, DIGIT
        mov  bx, 122
        mov  dx, 174
        call draw_digit
        mov  al, [sp_o]
        mov  ah, DIGIT
        mov  bx, 136
        mov  dx, 174
        call draw_digit
        cmp  word [speed], 0
        jge  .noR
        mov  word [txt_x], 148
        mov  word [txt_y], 178
        mov  byte [txt_c], RED
        mov  si, s_r
        call draw_text
.noR:   ret

;=======================================================
draw_fuel_bar:
        call calc_fuel
        mov  al, LGRAY
        mov  bx, 172
        mov  dx, 178
        mov  si, 62
        mov  cx, 11
        call fill_rect
        mov  al, BLACK
        mov  bx, 173
        mov  dx, 179
        mov  si, 60
        mov  cx, 9
        call fill_rect
        mov  al, [fc1]          ; half of 60 = 30 px, light top part
        mov  bx, 173
        mov  dx, 179
        mov  si, [fpx]
        mov  cx, 4
        call fill_rect
        mov  al, [fc2]         ; darker lower part
        mov  bx, 173
        mov  dx, 183
        mov  si, [fpx]
        mov  cx, 5
        call fill_rect
		
        ; tick marks under the bar: E, half, F
        mov  al, LGRAY
        mov  bx, 173
        mov  dx, 189
        mov  si, 1
        mov  cx, 2
        call fill_rect
        mov  al, LGRAY
        mov  bx, 203
        mov  dx, 189
        mov  si, 1
        mov  cx, 2
        call fill_rect
        mov  al, LGRAY
        mov  bx, 232
        mov  dx, 189
        mov  si, 1
        mov  cx, 2
        call fill_rect
        ret

;=====================================================
draw_wheel:
        mov  al, BLACK          ; left spoke
        mov  bx, 270
        mov  dx, 168
        mov  si, 24
        mov  cx, 5
        call fill_rect
        mov  al, BLACK          ; lower spoke
        mov  bx, 298
        mov  dx, 172
        mov  si, 5
        mov  cx, 28
        call fill_rect

        mov  bp, 132            ; bp= y (170-38)
.y:
        mov  ax, bp
        sub  ax, 170
        imul ax
        mov  [ysq], ax
        mov  cx, 262            ; cx = x (300-38)
.x:
        mov  ax, cx
        sub  ax, 300
        imul ax
        add  ax, [ysq]
        cmp  ax, 1444
        ja   .next              ; outside the wheel
        cmp  ax, 1089
        jae  .rim
        cmp  ax, 900
        jae  .grip
        cmp  ax, 49
        ja   .next              ; empty space between ring and hub
        cmp  ax, 36
        jae  .hubedge
        mov  al, LGRAY          ; hub
        jmp  .plot
.hubedge:
        mov  al, DGRAY
        jmp  .plot
.grip:
        mov  al, DGRAY
        jmp  .plot
.rim:
        mov  al, BLACK
.plot:
        mov  dx, bp
        call plot_pixel
.next:
        inc  cx
        cmp  cx, 338
        jbe  .x
        inc  bp
        cmp  bp, 208
        jbe  .y
        ret

;==================================================
draw_texts:
        mov  dh, 0              ; Dist line
        mov  dl, 4
        mov  bl, WHITE
        mov  si, s_dist
        call print_at
        mov  ax, [metres]
        cmp  ax, LEVEL_M
        jbe  .m_ok
        mov  ax, LEVEL_M
.m_ok:  call draw_num
        mov  si, s_dist2
        call draw_text

        mov  dh, 1              ; Score
        mov  dl, 6
        mov  bl, YELLOW
        mov  si, s_score
        call print_at
        mov  ax, [score]
        call draw_num

        mov  dh, 1              ; Time
        mov  dl, 0
        mov  bl, YELLOW
        mov  si, s_time
        call print_at

        mov  dh, 24             ; km/h
        mov  dl, 14
        mov  bl, LGRAY
        mov  si, s_kmh
        call print_at

        mov  dh, 21             ; fuel
        mov  dl, 22
        mov  bl, WHITE
        mov  si, s_fuel
        call print_at

        mov  dh, 24             ; E
        mov  dl, 21
        mov  bl, WHITE
        mov  si, s_e
        call print_at

        mov  dh, 24             ; F
        mov  dl, 28
        mov  bl, WHITE
        mov  si, s_f
        call print_at
        ret
		
		
;=== PHASE 2

init_phase2:
        mov  ax, 1130h          ; 8x8 ROM font
        mov  bh, 3
        int  10h
        mov  [font_off], bp
        mov  [font_seg], es
        mov  ax, cs
        add  ax, 1000h
        mov  [back_seg], ax
        add  ax, 1000h
        mov  [wheel_seg], ax
        mov  es, [back_seg]     ; es=back buffer for all drawing
        call make_wheel
        call make_turns
        ret

;============================================
make_wheel:
        push es
        mov  es, [wheel_seg]
        xor  di, di
        mov  al, KEYC
        mov  cx, 64000
        rep  stosb
        call draw_wheel
        pop  es
        ret


;====================================================
blit_wheel:            ;copy visible part of the wheel
        push ds
        call pick_wheel
        mov  ds, ax
        mov  si, 132*320+262
        mov  di, 132*320+262
        mov  bx, 68             ; visible rows
.row:   mov  cx, 58             ; visible columns
.px:    lodsb
        cmp  al, KEYC
        je   .skip
        mov  [es:di], al
.skip:  inc  di
        loop .px
        add  si, 320-58
        add  di, 320-58
        dec  bx
        jnz  .row
        pop  ds
        ret

;===================================================
render_scene:
        cmp  byte [mode], 0     ; phase 3
        je   .highway
        jmp  render_parking
.highway:
        call draw_background
        call draw_trees
        call draw_clouds
        call draw_road
        call draw_cars

        call draw_bonnet
        call draw_vents
        call draw_hud_panel
        call draw_time_bar

        call draw_speed_box
        call draw_fuel_bar
        call blit_wheel
        call draw_texts
        cmp  word [crash_t], 0
        je   .nocrash
        call draw_crash
.nocrash:
        ret


;============================================================
highway_level:
        call get_tick
        mov  [last_tick], ax
.loop:
        call get_tick           ; ax =tick counter
        mov  bx, ax
        sub  ax, [last_tick]
        jz   .loop 
        cmp  ax, 4
        jbe  .ok
        mov  ax, 4
.ok:    mov  [last_tick], bx
        mov  cx, ax 
.step:  push cx
        call update_game
        pop  cx
        cmp  word [state], 0
        jne  .over
        loop .step
        call render_scene 
        call present
        jmp  .loop
.over:
        call render_scene
        call draw_end_msg
        call present
        mov  byte [lastkey], 0
.wait:  cmp  byte [lastkey], 0  ; wait for any key
        je   .wait
        ret

;======================================================
reset_level:
        mov  word [speed], 0
        mov  word [lat], 8
        mov  word [tlane], 1
        mov  word [dist_lo], 0
        mov  word [dist_hi], 0
        mov  word [metres], 0
        mov  word [maxm], 0
        mov  word [score], 0
        mov  word [time_left], TIME_MAX
        mov  word [fuel], FUEL_MAX
        mov  word [scroll], 0
        mov  word [crash_t], 0
        mov  word [drag], 0
        mov  word [state], 0
        mov  byte [ev_left], 0
        mov  byte [ev_right], 0
        mov  word [patidx], NCARS
        xor  si, si
        mov  bp, NCARS
.car:   mov  ax, [init_z+si]
        mov  [car_z+si], ax
        mov  bx, si
        shr  bx, 1
        mov  al, [pat+bx]
        xor  ah, ah
        mov  [car_l+si], ax
        add  si, 2
        dec  bp
        jnz  .car
        ret
;==========================================================
update_game:
        test byte [keys+01h], 1         ; esc
        jz   .noesc
        mov  word [state], 4
        ret
.noesc:
        ; lane change
        cmp  byte [ev_left], 0
        je   .noleft
        mov  byte [ev_left], 0
        cmp  word [speed], 0
        je   .noleft
        cmp  word [tlane], 0
        je   .noleft
        dec  word [tlane]
.noleft:
        cmp  byte [ev_right], 0
        je   .noright
        mov  byte [ev_right], 0
        cmp  word [speed], 0
        je   .noright
        cmp  word [tlane], 2
        je   .noright
        inc  word [tlane]
.noright:
        ; slide the car
        mov  ax, [tlane]
        mov  cl, 3
        shl  ax, cl                     ; target = lane * 8
        mov  bx, [lat]
        cmp  bx, ax
        je   .latdone
        jl   .latup
        sub  bx, LATSTEP
        jmp  .latstore
.latup: add  bx, LATSTEP
.latstore:
        mov  [lat], bx
.latdone:

        ; speed
        mov  ax, [speed]
        test byte [keys+39h], 1         ; Space
        jnz  .brake
        test byte [keys+48h], 1         ; Up arrow
        jnz  .accel
        test byte [keys+50h], 1         ; Down arrow
        jnz  .down
        jmp  .coast
.brake:                                 ; slow down to 0
        cmp  ax, 0
        je   .spd_done
        jl   .brk_neg
        sub  ax, BRAKE
        jns  .spd_done
        xor  ax, ax
        jmp  .spd_done
.brk_neg:
        add  ax, BRAKE
        js   .spd_done
        xor  ax, ax
        jmp  .spd_done
.accel:
        add  ax, ACCEL
        cmp  ax, MAXSPEED
        jle  .spd_done
        mov  ax, MAXSPEED
        jmp  .spd_done
.down:
        cmp  ax, 0
        jg   .coast
        dec  ax
        cmp  ax, -MAXREV
        jge  .spd_done
        mov  ax, -MAXREV
        jmp  .spd_done
.coast:
        cmp  ax, 0
        je   .spd_done
        jl   .coast_neg
        inc  word [drag]
        test word [drag], 3
        jnz  .spd_done
        dec  ax
        jmp  .spd_done
.coast_neg:
        inc  ax
.spd_done:
        mov  [speed], ax
        cmp  byte [mode], 0     ; phase 3
        je   .highway
        jmp  park_update
.highway:

        ; distance, road scroll and fuel
        test ax, ax
        jz   .still
        mov  bx, 5
        imul bx
        add  [dist_lo], ax
        adc  [dist_hi], dx
        jns  .distok
        mov  word [dist_lo], 0
        mov  word [dist_hi], 0
.distok:
        mov  ax, [speed]
        mov  cl, 6
        shl  ax, cl
        add  [scroll], ax
        mov  ax, [speed]
        test ax, ax
        jns  .abs
        neg  ax
.abs:   xor  dx, dx
        mov  bx, 8
        div  bx 
        add  ax, 3
        cmp  [fuel], ax
        jbe  .empty
        sub  [fuel], ax
        jmp  .still
.empty: 
	mov  word [fuel], 0
	
	
.still:
        ; metres and score
        mov  ax, [dist_lo]
        mov  dx, [dist_hi]
        mov  bx, 320
        div  bx
        mov  [metres], ax
        cmp  ax, [maxm]
        jbe  .noscore
        mov  bx, ax
        sub  bx, [maxm]
        add  [score], bx
        mov  [maxm], ax
.noscore:
        dec  word [time_left]
        cmp  word [crash_t], 0
        je   .nocr
        dec  word [crash_t]
.nocr:
        ; traffic
        xor  si, si 
        mov  bp, NCARS
.car:
        mov  ax, [speed]
        add  ax, CARSPEED
        shl  ax, 1
        sub  [car_z+si], ax
        mov  ax, [car_z+si]
        cmp  ax, ZPASS
        jl   .respawn 
        cmp  ax, ZHIT
        jg   .nextcar
        mov  ax, [car_l+si] 
        mov  cl, 3
        shl  ax, cl  
        sub  ax, [lat] 
        jns  .gap
        neg  ax
.gap:   cmp  ax, 6
        jge  .nextcar 
        call crash
.respawn:
        add  word [car_z+si], NCARS*SPACING 
        mov  bx, [patidx]
        mov  al, [pat+bx]
        xor  ah, ah
        mov  [car_l+si], ax
        inc  bx
        cmp  bx, PATLEN
        jb   .patok
        xor  bx, bx
.patok: mov  [patidx], bx
.nextcar:
        add  si, 2
        dec  bp
        jnz  .car

        ; end of level 
        cmp  word [metres], LEVEL_M
        jae  .win
        cmp  word [time_left], 0
        je   .timeup
        cmp  word [fuel], 0
        je   .nofuel
        ret
.win:    mov  word [state], 1
        ret
.timeup: mov  word [state], 2
        ret
.nofuel: mov  word [state], 3
        ret

;=====================================================
crash:
        mov  word [speed], 0
        mov  ax, [score]
        sub  ax, CRASH_PEN
        jae  .ok
        xor  ax, ax
.ok:    mov  [score], ax
        mov  word [crash_t], CRASH_TICKS
        ret

; ============================================================
; INT 9
isr9:
        push ax
        push bx
        push ds
        push cs
        pop  ds
        in   al, 60h            ; scancode
        cmp  al, 0E0h
        je   .ack
        mov  bl, al
        and  bl, 7Fh
        xor  bh, bh 
        test al, 80h
        jnz  .up
        cmp  byte [keys+bx], 0
        jne  .ack          
        mov  byte [keys+bx], 1
        mov  [lastkey], al
        cmp  al, 4Bh            ; Left
        jne  .nl
        mov  byte [ev_left], 1
.nl:    cmp  al, 4Dh            ; Right
        jne  .ack
        mov  byte [ev_right], 1
        jmp  .ack
.up:    mov  byte [keys+bx], 0
.ack:   in   al, 61h 
        mov  ah, al
        or   al, 80h
        out  61h, al
        mov  al, ah
        out  61h, al
        mov  al, 20h            ; end of interrupt for the PIC
        out  20h, al
        pop  ds
        pop  bx
        pop  ax
        iret

install_kbd:     ; hook
        mov  ax, 3509h  
        int  21h
        mov  [old9_off], bx
        mov  [old9_seg], es
        mov  dx, isr9
        mov  ax, 2509h 
        int  21h
        mov  es, [back_seg]
        ret

remove_kbd:      ; unhook
        mov  dx, [old9_off]
        mov  ax, [old9_seg]
        push ds
        mov  ds, ax
        mov  ax, 2509h  
        int  21h
        pop  ds
        ret

;==========================================
get_tick:
        push cx
        push dx
        xor  ah, ah
        int  1Ah
        mov  ax, dx
        pop  dx
        pop  cx
        ret

;=============================================
present:  ;  copy the back buffer to the screen (A000)
        mov  dx, 3DAh 
.w1:    in   al, dx
        test al, 8
        jnz  .w1
.w2:    in   al, dx
        test al, 8
        jz   .w2
        push ds
        push es
        mov  ax, 0A000h
        mov  es, ax
        mov  ax, [back_seg]
        mov  ds, ax
        xor  si, si
        xor  di, di
        mov  cx, 32000
        rep  movsw
        pop  es
        pop  ds
        ret

;=================================================
calc_time:
        mov  ax, [time_left]
        xor  dx, dx
        mov  bx, TIME_DIV
        div  bx
        mov  [tpx], ax
        ret

;======================================
calc_speed_digits:
        mov  ax, [speed]
        test ax, ax
        jns  .pos
        neg  ax
.pos:   xor  dx, dx
        mov  bx, 100
        div  bx 
        mov  [sp_h], al
        mov  ax, dx
        mov  bl, 10
        div  bl
        mov  [sp_t], al
        mov  [sp_o], ah
        ret

;=================================
calc_fuel:
        mov  ax, [fuel]
        mov  cl, 8
        shr  ax, cl
        mov  [fpx], ax
        mov  byte [fc1], FUELG
        mov  byte [fc2], FUELG2
        cmp  ax, LOW_FUEL
        jae  .colok
        mov  byte [fc1], RED
        mov  byte [fc2], RED
.colok: ret

;============================================================
; TRAFFIC

place_cars:
        xor  si, si
        mov  bp, NCARS
.clr:   mov  word [done+si], 0
        add  si, 2
        dec  bp
        jnz  .clr
        mov  word [nvis], 0
        mov  word [outp], cars
        mov  bp, NCARS
.pick:
        xor  si, si
        mov  di, -1
        xor  dx, dx             ; dx = its distance
        mov  cx, NCARS
.scan:  cmp  word [done+si], 0
        jne  .snext
        mov  ax, [car_z+si]
        cmp  ax, dx
        jle  .snext
        mov  dx, ax
        mov  di, si
.snext: add  si, 2
        loop .scan
        cmp  di, -1
        je   .end
        mov  word [done+di], 1
        call place_car_i
        dec  bp
        jnz  .pick
.end:   ret

;======================================
place_car_i:
        mov  bx, [car_z+di]
        cmp  bx, 768
        jl   .hide
        mov  ax, 61440
        xor  dx, dx
        div  bx
        cmp  ax, 5
        jb   .hide
        mov  [dyv], ax
        mov  bx, ax
        shr  bx, 1
        mov  si, ax
        shr  si, 1
        shr  si, 1
        add  ax, bx
        add  ax, si
        add  ax, ROADBASE
		
		
        mov  [rw], ax
        mov  bx, ax
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        add  ax, bx
        mov  cl, 5
        shr  ax, cl
        cmp  ax, 4
        jae  .w_ok
        mov  ax, 4
.w_ok:  mov  [car_w], ax
        mov  bx, ax
        shl  ax, 1
        add  ax, bx
        shr  ax, 1
        shr  ax, 1
        mov  [car_h], ax
        mov  ax, HORIZON 
        add  ax, [dyv]
        sub  ax, [car_h]
        mov  [car_y], ax
		
		
        mov  ax, [car_l+di]     ; centre x
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1              ; lane * 8
        sub  ax, [lat]
        imul word [rw] 
        mov  bx, 12
        idiv bx
        add  ax, 160
        mov  bx, [car_w]
        shr  bx, 1
        sub  ax, bx 
		
		
        mov  [car_x], ax
        mov  bx, di
        shr  bx, 1
        mov  al, [car_col+bx]   ; every car has its own colour
        xor  ah, ah
        mov  [car_c], ax
        mov  bx, [outp]
        mov  ax, [car_x]
        mov  [bx], ax
        mov  ax, [car_y]
        mov  [bx+2], ax
        mov  ax, [car_w]
		
		
        mov  [bx+4], ax
        mov  ax, [car_h]
        mov  [bx+6], ax
        mov  ax, [car_c]
        mov  [bx+8], ax
        add  word [outp], 10
        inc  word [nvis]
.hide:  ret

;============================================================
; TEXT  (8x8 ROM font)

set_cursor:
        push ax
        mov  al, dl
        xor  ah, ah
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        mov  [txt_x], ax
        mov  al, dh
        xor  ah, ah
        shl  ax, 1
        shl  ax, 1
        shl  ax, 1
        mov  [txt_y], ax
        mov  [txt_c], bl
        pop  ax
        ret

; aL = character
put_char:
        push bx
        push dx
        mov  bx, [txt_x]
        mov  dx, [txt_y]
        call draw_char
        add  word [txt_x], 8
        pop  dx
        pop  bx
        ret

;============================================
draw_char:
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push ds
        xor  ah, ah
        mov  cl, 3
        shl  ax, cl
        mov  si, [font_off]
        add  si, ax
        mov  di, dx
        mov  cl, 6
        shl  di, cl
        mov  cx, di
        shl  di, 1
        shl  di, 1
        add  di, cx
        add  di, bx
        mov  dl, [txt_c] 
        mov  bh, 8              ; 8 rows
        mov  ax, [font_seg]
        mov  ds, ax 
.row:   
		lodsb
        mov  cx, 8
.bit:   shl  al, 1
        jnc  .off
        mov  [es:di], dl
.off:   inc  di
        loop .bit
        add  di, 312            ; next row
        dec  bh
        jnz  .row
        pop  ds
        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        ret

;====================================================
draw_text:
.next:  lodsb
        test al, al
        jz   .done
        mov  bx, [txt_x]
        mov  dx, [txt_y]
        call draw_char
        add  word [txt_x], 8
        jmp  .next
.done:  ret

;============================================
draw_center:
        push si
        xor  cx, cx
.len:   cmp  byte [si], 0
        je   .got
        inc  si
        inc  cx
        jmp  .len
.got:   pop  si
        shl  cx, 1
        shl  cx, 1
        mov  ax, 160
        sub  ax, cx
        mov  [txt_x], ax
        call draw_text
        ret
;==================================================
draw_num:
        push bx
        push dx
        push di
        push si
        mov  di, numbuf+5
        mov  byte [di], 0
        mov  bx, 10
.d:     xor  dx, dx
        div  bx                 ; dx=next digit
        add  dl, '0'
        dec  di
        mov  [di], dl
        test ax, ax
        jnz  .d
        mov  si, di
        call draw_text
        pop  si
        pop  di
        pop  dx
        pop  bx
        ret

;====================================
draw_crash:
        mov  al, RED
        mov  bx, 100
        mov  dx, 104
        mov  si, 120
        mov  cx, 22
        call fill_rect
        mov  al, BLACK
        mov  bx, 102
        mov  dx, 106
        mov  si, 116
        mov  cx, 18
        call fill_rect
        mov  byte [txt_c], WHITE
        mov  word [txt_y], 111
        mov  si, s_crash
        call draw_center
        ret

;end of level message================
draw_end_msg:
        mov  al, WHITE
        mov  bx, 70
        mov  dx, 60
        mov  si, 180
        mov  cx, 84
        call fill_rect
        mov  al, BLACK
        mov  bx, 72
        mov  dx, 62
        mov  si, 176
        mov  cx, 80
        call fill_rect

        cmp  word [state], 1    ; if win = green else red
        mov  al, GREEN
        je   .c1
        mov  al, RED
.c1:    
		
		mov  [txt_c], al
        mov  word [txt_y], 70
        mov  bx, [state]
        dec  bx
        shl  bx, 1
        mov  si, [msg_title+bx]
        call draw_center

        mov  byte [txt_c], WHITE
        mov  word [txt_y], 86
        mov  bx, [state]
        dec  bx
        shl  bx, 1
        mov  si, [msg_sub+bx]
        call draw_center

        mov  byte [txt_c], YELLOW
        mov  word [txt_y], 102
        mov  word [txt_x], 112
        mov  si, s_score
        call draw_text
        mov  ax, [score]
        call draw_num

        mov  byte [txt_c], LGRAY
        mov  word [txt_y], 120
        mov  si, s_anykey
        call draw_center
        ret


;============================================================
; PHASE 3

draw_menu:
        call draw_background
        call draw_trees
        call draw_clouds
        call draw_bonnet
        mov  al, WHITE
        mov  bx, 40
        mov  dx, 24
        mov  si, 240
        mov  cx, 108
        call fill_rect
        mov  al, BLACK
        mov  bx, 42
        mov  dx, 26
        mov  si, 236
        mov  cx, 104
        call fill_rect
        mov  al, YELLOW
        mov  dx, 34
        mov  si, s_mtitle
        call menu_line
        mov  al, WHITE
        mov  dx, 54
        mov  si, s_m1
        call menu_line
        mov  al, WHITE
        mov  dx, 68
        mov  si, s_m2
        call menu_line
        mov  al, LGRAY
        mov  dx, 88
        mov  si, s_m3
        call menu_line
        mov  al, LGRAY
        mov  dx, 100
        mov  si, s_m4
        call menu_line
        ret

menu_line:                      ; al = colour, dx = row y, si = text
        mov  [txt_c], al
        mov  [txt_y], dx
        call draw_center
        ret

;===========================================================
reset_park:
        mov  word [ppos], 0
        mov  word [score], PARK_SCORE
        mov  byte [inbay], 0
        ret

;===========================================================

park_update:
        mov  ax, [speed]
        cmp  ax, PARK_MAXSPEED
        jle  .spok
        mov  ax, PARK_MAXSPEED
        mov  [speed], ax
.spok:  shl  ax, 1              ; position moves speed*2 units per tick
        add  [ppos], ax
        jns  .posok
        mov  word [ppos], 0     ; wall behind the start
        mov  word [speed], 0
.posok:
        ; fuel
        mov  ax, [speed]
        test ax, ax
        jz   .fuelok
        jns  .abs
        neg  ax
.abs:   xor  dx, dx
        mov  bx, 8
        div  bx
        add  ax, 3
        cmp  [fuel], ax
        jbe  .empty
        sub  [fuel], ax
        jmp  .fuelok
.empty: mov  word [fuel], 0
.fuelok:
        dec  word [time_left]
        cmp  word [crash_t], 0
        je   .nocr
        dec  word [crash_t]
.nocr:

        xor  si, si
        mov  bp, NOBS
.ob:    mov  ax, [obs+si+2]     ; object pos
        sub  ax, [ppos]
        mov  bx, ax
        jns  .a1
        neg  ax
.a1:    cmp  ax, [obs+si+6]
        jge  .nxt
        mov  ax, [obs+si]
        sub  ax, [lat]
        jns  .a2
        neg  ax
.a2:    cmp  ax, [obs+si+4] 
        jge  .nxt
        call crash
        mov  ax, [obs+si+2]
        test bx, bx
        jle  .behind
        sub  ax, [obs+si+6]
        sub  ax, 64
        jmp  .set
.behind:
        add  ax, [obs+si+6]
        add  ax, 64
.set:   mov  [ppos], ax
.nxt:   add  si, 8
        dec  bp
        jnz  .ob

        ; inside the bay
        mov  byte [inbay], 0
        cmp  word [lat], 8
        jne  .nobay
        mov  ax, [ppos]
        cmp  ax, PB_LO
        jb   .nobay
        cmp  ax, PB_HI
        ja   .nobay
        mov  byte [inbay], 1
.nobay:
        ; end of level
        cmp  byte [inbay], 0
        je   .notin
        cmp  word [speed], 0
        jne  .notin
        mov  word [state], 1    ; stopped fully inside
        ret
.notin: cmp  word [time_left], 0
        je   .timeup
        cmp  word [fuel], 0
        je   .nofuel
        ret
.timeup: mov word [state], 2
        ret
.nofuel: mov word [state], 3
        ret

;===========================================================
render_parking:
        call draw_background
        call draw_trees
        call draw_clouds
        call draw_lot
        call park_cars
        call draw_cones
        call draw_bonnet
        call draw_vents
        call draw_hud_panel
        call draw_time_bar
        call draw_speed_box
        call draw_fuel_bar
        call blit_wheel
        call draw_texts
        call draw_park_hud
        cmp  word [crash_t], 0
        je   .nocrash
        call draw_crash
.nocrash:
        ret

;===========================================================
road_w:          
        mov  ax, bp
        mov  bx, ax
        shr  bx, 1
        mov  si, ax
        shr  si, 1
        shr  si, 1
        add  ax, bx
        add  ax, si
        add  ax, ROADBASE
        mov  [rw], ax
        ret

lat_to_x:
        sub  ax, [lat]
        imul word [rw]
        mov  bx, 12
        idiv bx
        add  ax, 160
        ret

;===========================================================
draw_lot:
        mov  al, ROAD
        xor  bx, bx
        mov  dx, HORIZON+LOT_FAR
        mov  si, 320
        mov  cx, DASHTOP-HORIZON-LOT_FAR
        call fill_rect

        mov  ax, [ppos]
        and  ax, 511
        mov  [lot_off], ax
        mov  bp, 1
.ln:    mov  ax, bp
        mov  cl, 9
        shl  ax, cl             ; 512 * no
        sub  ax, [lot_off] 
        cmp  ax, 740
        jl   .lnext
        mov  bx, ax
        mov  ax, 61440
        xor  dx, dx
        div  bx                 ; ax = rows below the horizon
        mov  dx, ax
        add  dx, HORIZON
        mov  al, ROAD_DK
        xor  bx, bx
        mov  si, 320
        call hline
.lnext: inc  bp
        cmp  bp, 9
        jb   .ln

        ; bay
        mov  ax, BAY_FAR
        sub  ax, [ppos]
        cmp  ax, 740
        jl   .nobay
        mov  bx, ax
        mov  ax, 61440
        xor  dx, dx
        div  bx
        mov  [bay_f], ax
        mov  ax, BAY_NEAR
        sub  ax, [ppos]
        cmp  ax, 740
        jg   .nearok
        mov  ax, 83
        jmp  .nset
.nearok:
        mov  bx, ax
        mov  ax, 61440
        xor  dx, dx
        div  bx
.nset:  mov  [bay_n], ax
        mov  bp, [bay_f]
.brow:  call bay_geom
        mov  al, BAYC
        cmp  bp, [bay_f]
        je   .edge
        cmp  bp, [bay_n]
        jne  .fill
.edge:  mov  al, WHITE
.fill:  mov  bx, [bay_cx]
        sub  bx, [bay_hw]
        mov  si, [bay_hw]
        shl  si, 1
        inc  si
        mov  dx, bp
        add  dx, HORIZON
        call hline
        mov  al, WHITE          ; side lines
        mov  si, 2
        call hline
        mov  bx, [bay_cx]
        add  bx, [bay_hw]
        dec  bx
        call hline
        inc  bp
        cmp  bp, [bay_n]
        jbe  .brow

        ; letter P in middle of  bay
        mov  ax, [bay_n]
        sub  ax, [bay_f]
        cmp  ax, 9
        jb   .nobay
        mov  ax, [bay_n]
        add  ax, [bay_f]
        shr  ax, 1
        mov  bp, ax
        call bay_geom
        cmp  word [bay_hw], 8
        jb   .nobay
        mov  ax, bp
        add  ax, HORIZON-4
        mov  [txt_y], ax
        mov  ax, [bay_cx]
        sub  ax, 4
        mov  [txt_x], ax
        mov  byte [txt_c], WHITE
        mov  al, 'P'
        call put_char
.nobay: ret

bay_geom:
        call road_w
        mov  ax, 8              ; ay in middle lane
        call lat_to_x
        mov  [bay_cx], ax
        mov  ax, [rw]
        xor  dx, dx
        mov  bx, 3
        div  bx
        mov  [bay_hw], ax
        ret

;===========================================================
park_cars:
        xor  si, si
        xor  bx, bx
.c:     mov  ax, [obs+bx+2]
        sub  ax, [ppos]
        mov  [car_z+si], ax
        mov  ax, [obs+bx]
        mov  cl, 3
        shr  ax, cl
        mov  [car_l+si], ax
        add  si, 2
        add  bx, 8
        cmp  si, 6
        jb   .c
        mov  word [car_z+6], 0
        call draw_cars
        ret

;===========================================================
draw_cones: 
        mov  word [cn_i], 3*8
.cone:  mov  si, [cn_i]
        mov  ax, [obs+si+2]
        sub  ax, [ppos]
        cmp  ax, 768
        jl   .nc
        mov  bx, ax
        mov  ax, 61440
        xor  dx, dx
        div  bx
        mov  bp, ax
        mov  [dyv], ax
        call road_w
        mov  si, [cn_i]
        mov  ax, [obs+si]
        call lat_to_x
        mov  [cn_x], ax
        mov  ax, [rw]
        mov  bx, 9
        mul  bx
        mov  cl, 5
        shr  ax, cl
        xor  dx, dx
        mov  bx, 3
        div  bx
        cmp  ax, 4
        jae  .wok
        mov  ax, 4
.wok:   mov  [cn_w], ax
        mov  bx, ax
        shr  bx, 1
        add  ax, bx
        mov  [cn_h], ax 
        xor  dx, dx
        mov  bx, 3
        div  bx
        mov  [cn_b], ax         ; row of the white stripe
        mov  ax, HORIZON
        add  ax, [dyv]
        sub  ax, [cn_h]
        mov  [cn_y], ax
        xor  bp, bp
.cr:    mov  ax, [cn_w]
        mov  bx, bp
        inc  bx
        mul  bx
        div  word [cn_h]
        cmp  ax, 1
        jae  .w1
        mov  ax, 1
.w1:    mov  si, ax
        shr  ax, 1
        mov  bx, [cn_x]
        sub  bx, ax
        mov  dx, [cn_y]
        add  dx, bp
        mov  al, ORANGE
        mov  cx, bp
        sub  cx, [cn_b]
        cmp  cx, 1
        ja   .co
        mov  al, WHITE
.co:    call hline
        inc  bp
        cmp  bp, [cn_h]
        jb   .cr
        mov  al, DGRAY          ; base plate
        mov  bx, [cn_w]
        shr  bx, 1
        neg  bx
        add  bx, [cn_x]
        dec  bx
        mov  dx, [cn_y]
        add  dx, [cn_h]
        mov  si, [cn_w]
        add  si, 2
        call hline
.nc:    add  word [cn_i], 8
        cmp  word [cn_i], NOBS*8
        jb   .cone
        ret

;===========================================================
calc_sensor:
        mov  word [sgap], 0FFFFh
        xor  si, si
        mov  bp, NOBS
.o:     mov  ax, [obs+si]
        sub  ax, [lat]
        jns  .a1
        neg  ax
.a1:    mov  bx, [obs+si+4]
        add  bx, 2
        cmp  ax, bx
        jge  .n                 ; not in our way
        mov  ax, [obs+si+2]
        sub  ax, [ppos]
        cmp  word [speed], 0
        jge  .fw
        neg  ax                 ; reversing
.fw:    test ax, ax
        js   .n
        sub  ax, [obs+si+6]
        jns  .g
        xor  ax, ax
.g:     cmp  ax, [sgap]
        jae  .n
        mov  [sgap], ax
.n:     add  si, 8
        dec  bp
        jnz  .o
        ret

;===========================================================
draw_park_hud:
        mov  al, DASH_DK
        mov  bx, 32
        xor  dx, dx
        mov  si, 140
        mov  cx, 8
        call fill_rect
        mov  dh, 0
        mov  dl, 4
        mov  bl, WHITE
        mov  si, s_bay
        call print_at
        mov  ax, BAY_NEAR
        sub  ax, [ppos]
        jns  .bok
        xor  ax, ax
.bok:   mov  cl, 7
        shr  ax, cl             ; metres
        call draw_num
        mov  si, s_m
        call draw_text

        mov  al, WHITE          ; banner at the top
        mov  bx, 176
        mov  dx, 2
        mov  si, 142
        mov  cx, 14
        call fill_rect
        mov  al, BLACK
        mov  bx, 177
        mov  dx, 3
        mov  si, 140
        mov  cx, 12
        call fill_rect
        mov  byte [txt_c], YELLOW
        mov  word [txt_x], 179
        mov  word [txt_y], 5
        mov  si, s_banner
        call draw_text

        call calc_sensor 
        mov  byte [txt_c], WHITE
        mov  word [txt_x], 116
        mov  word [txt_y], 126
        mov  si, s_sensor
        call draw_text
        mov  ax, [sgap]
        mov  cl, 7
        shr  ax, cl
        cmp  ax, 99
        jbe  .sok
        mov  ax, 99
.sok:   call draw_num
        mov  si, s_m
        call draw_text
        mov  ax, [sgap]
        xor  dx, dx
        mov  bx, 192
        div  bx
        cmp  ax, 5
        jbe  .lok
        mov  ax, 5
.lok:   mov  bx, 6
        sub  bx, ax
        mov  [lit], bx
        xor  bp, bp
.sq:    mov  al, DGRAY
        cmp  bp, [lit]
        jae  .sc
        mov  al, GREEN          ; far
        cmp  bp, 2
        jb   .sc
        mov  al, YELLOW         ; closer
        cmp  bp, 4
        jb   .sc
        mov  al, RED            ; very close
.sc:    mov  bx, bp
        shl  bx, 1
        mov  cx, bx
        shl  bx, 1
        shl  bx, 1
        add  bx, cx             ; 10 * no
        add  bx, 131
        mov  dx, 136
        mov  si, 8
        mov  cx, 5
        call fill_rect
        inc  bp
        cmp  bp, 6
        jb   .sq

        cmp  byte [inbay], 0
        je   .nohint
        mov  byte [txt_c], GREEN
        mov  word [txt_y], 112
        mov  si, s_inbay
        call draw_center
.nohint: ret


;============================================================
; BONUS steering wheel

make_turns:
        mov  ax, [wheel_seg]
        add  ax, 1000h
        mov  word [turn_dir], -1
        call turn_wheel
        mov  ax, [wheel_seg]
        add  ax, 2000h
        mov  word [turn_dir], 1
        call turn_wheel
        ret

turn_wheel:                     ; ax = layer segment
        push es
        mov  es, ax
        xor  di, di
        mov  al, KEYC
        mov  cx, 64000
        rep  stosb
        call draw_wheel
        mov  al, KEYC           ; erase straight spokes
        mov  bx, 271
        mov  dx, 168
        mov  si, 22
        mov  cx, 5
        call fill_rect
        mov  bx, 298
        mov  dx, 178
        mov  si, 5
        mov  cx, 22
        call fill_rect
        mov  ax, 88
        imul word [turn_dir]
        neg  ax
        mov  [spoke_uy], ax
        mov  word [spoke_ux], -240
        call spoke
        mov  ax, 88
        imul word [turn_dir]
        neg  ax
        mov  [spoke_ux], ax
        mov  word [spoke_uy], 240
        call spoke
        pop  es
        ret

spoke:
        mov  bp, 10
.t:     mov  ax, [spoke_ux]
        imul bp
        add  ax, 128
        mov  cl, 8
        sar  ax, cl
        add  ax, 298
        mov  bx, ax
        mov  ax, [spoke_uy]
        imul bp
        add  ax, 128
        mov  cl, 8
        sar  ax, cl
        add  ax, 168
        mov  dx, ax
        mov  al, BLACK
        mov  si, 4
        mov  cx, 4
        call fill_rect
        inc  bp
        cmp  bp, 27
        jbe  .t
        ret

pick_wheel:                     ; ax = layer to draw
        mov  ax, [wheel_seg]
        mov  bx, [tlane]
        mov  cl, 3
        shl  bx, cl
        cmp  bx, [lat]
        je   .done
        jg   .right
        add  ax, 1000h
        ret
.right: add  ax, 2000h
.done:  ret

; ============================================================
; data

rw      dw 0
lw      dw 0
dyv     dw 0
thk     dw 0
car_x   dw 0
car_y   dw 0
car_w   dw 0
car_h   dw 0
car_c   dw 0
car_t   dw 0

dg_x    dw 0
dg_y    dw 0
dg_c    db 0
dg_m    db 0

ysq     dw 0 

pal_table:
; 	  colour number,   R,  G,  B  (0-63)
        db ORANGE,    63, 33,  4    
        db SKY1,      16, 38, 62
        db SKY2,      24, 46, 63
        db SKY3,      34, 53, 63
        db SKY4,      46, 59, 63
        db GRASS1,    22, 40, 14
        db GRASS2,    17, 33, 11
        db TREES,     10, 26, 12
        db ROAD,      26, 26, 30
        db DASH,      14, 14, 20
        db DASH_LT,   30, 30, 38
        db DASH_DK,    6,  6, 10
        db CBLUE,      8, 18, 56
        db CCYAN,      6, 48, 52
        db FUELG,     22, 60, 26
        db FUELG2,     8, 42, 14
        db DIGIT,     63, 52,  6
        db CLOUD,     62, 63, 63
        db ROAD_DK,   15, 15, 19
pal_end:


grass_bands:  ; height(rows) of each 6 grass sections
        dw 8, 10, 12, 14, 16, 24    ; total =84 rows
		
tree_h:  ; ecah tree height
        db 4, 6, 5, 7, 4, 3, 5, 6, 7, 5
        db 4, 6, 3, 5, 6, 4, 5, 7, 6, 4
		
cars: 
; 			x,   y,   width, height, colour
        dw 175,   93,    7,    6,    CCYAN
        dw 128,  100,   12,    9,    CBLUE
        dw 199,  120,   22,   15,    LGRAY
        dw 0,      0,    0,    0,    0
		
; 7-segment data
seg_masks:
        db 3Fh, 06h, 5Bh, 4Fh, 66h, 6Dh, 7Dh, 07h, 7Fh, 6Fh
		
seg_rects:
;   		x , y , width, height
        db 1,  0, 8, 2          ; a  top
        db 8,  1, 2, 7          ; b  upper right
        db 8,  8, 2, 7          ; c  lower right
        db 1, 14, 8, 2          ; d  bottom
        db 0,  8, 2, 7          ; e  lower left
        db 0,  1, 2, 7          ; f  upper left
        db 1,  7, 8, 2          ; g  middle
		
s_dist  db 'DIST ', 0
s_score db 'SCORE ', 0
s_time  db 'Time', 0
s_kmh   db 'km/h', 0
s_fuel  db 'FUEL', 0
s_e     db 'E', 0
s_f     db 'F', 0

;===========================================================
; PHASE 2 data

speed     dw 0 
lat       dw 8
tlane     dw 1
dist_lo   dw 0
dist_hi   dw 0
metres    dw 0
maxm      dw 0
score     dw 0
time_left dw 0                  ; ticks
fuel      dw 0
scroll    dw 0
crash_t   dw 0
patidx    dw 0
drag      dw 0
state     dw 0                  ; 0 running, 1 won, 2 time, 3 fuel, 4 wsc
last_tick dw 0
ev_left   db 0
ev_right  db 0
lastkey   db 0
keys      times 128 db 0

; traffic
car_z     dw 0, 0, 0, 0 
car_l     dw 0, 0, 0, 0
done      dw 0, 0, 0, 0
init_z    dw 150*128, 110*128, 70*128, 30*128

pat       db 0, 2, 1, 0, 2, 0, 1, 2, 1
car_col   db CBLUE, CCYAN, LGRAY, YELLOW
nvis      dw 0
outp      dw 0


road_cx dw 0
sp_h    db 0 
sp_t    db 0
sp_o    db 0
tpx     dw 0
fpx     dw 0
fc1     db 0
fc2     db 0
txt_x   dw 0
txt_y   dw 0
txt_c   db 0
numbuf  db 0, 0, 0, 0, 0, 0
font_off dw 0
font_seg dw 0
back_seg dw 0 
wheel_seg dw 0
old9_off dw 0                   ; old keyboard int
old9_seg dw 0



s_dist2 db ' / 1000 m', 0
s_r     db 'R', 0
s_crash db 'CRASH!  -50', 0
s_anykey db 'Press any key', 0

s_win   db 'LEVEL COMPLETE!', 0
s_tout  db 'TIME UP!', 0
s_nofuel db 'OUT OF FUEL!', 0
s_quit  db 'LEVEL STOPPED', 0
s_win2  db 'You reached 1000 m', 0
s_tout2 db 'The time ran out', 0
s_nofuel2 db 'The tank is empty', 0
s_quit2 db 'Esc was pressed', 0
msg_title dw s_win, s_tout, s_nofuel, s_quit
msg_sub   dw s_win2, s_tout2, s_nofuel2, s_quit2

;===========================================================
; PHASE 3 data

mode      db 0                  ; 0 highway, 1 parking
inbay     db 0
ppos      dw 0
sgap      dw 0
lit       dw 0
lot_off   dw 0
bay_f     dw 0
bay_n     dw 0
bay_cx    dw 0
bay_hw    dw 0
cn_i      dw 0
cn_x      dw 0
cn_y      dw 0
cn_w      dw 0
cn_h      dw 0
cn_b      dw 0

obs:
;     lane position, position in the lot, half width, half length
        dw  0,  16*128+64, 6, 512      ; parked car, left of the bay
        dw 16,  16*128+64, 6, 512      ; parked car, right of the bay
        dw  8,  28*128,    6, 512      ; parked car behind the bay
        dw  4,  14*128,    3, 320      ; cone, left
        dw 12,  14*128,    3, 320      ; cone, right

s_mtitle db 'DR. DRIVING LITE', 0
s_m1    db '1 - HIGHWAY (LEVEL 1)', 0
s_m2    db '2 - PARKING (LEVEL 2)', 0
s_m3    db 'Up: go   Space: brake', 0
s_m4    db 'Down: reverse  Esc: quit', 0
s_banner db 'PARKING - LEVEL 2', 0
s_bay   db 'BAY ', 0
s_m     db ' m', 0
s_sensor db 'SENSOR ', 0
s_inbay db 'IN THE BAY - STOP!', 0
s_pwin2 db 'The car is in the bay', 0
turn_dir  dw 0
spoke_ux  dw 0
spoke_uy  dw 0