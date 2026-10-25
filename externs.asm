;---------------------------------------
externs  ;C64 OS KERNAL Link Table

        #inc_h "memory"
pgalloc     #syscall lmem,pgalloc_

        #inc_h "screen"
markredraw  #syscall lscr,markredraw_         
layerpush   #syscall lscr,layerpush_
ctx2scr     #syscall lscr,ctx2scr_

         #inc_h "service"
quitapp     #syscall lser,quitapp_
loadlib     #syscall lser,loadlib_
unldlib     #syscall lser,unldlib_
loadreloc   #syscall lser,loadreloc_

         #inc_h "file"
fopen       #syscall lfil,fopen_
fread       #syscall lfil,fread_
fwrite      #syscall lfil,fwrite_
fclose      #syscall lfil,fclose_

         #inc_h "timers"
timeque     #syscall ltim,timeque_
msgapp      #syscall ltim,msgapp_

         #inc_h "toolkit"
classptr    #syscall ltkt,classptr_
tknew       #syscall ltkt,tknew_
appendto    #syscall ltkt,appendto_
getmethod   #syscall ltkt,getmethod_
tkupdate    #syscall ltkt,tkupdate_
tkmouse     #syscall ltkt,tkmouse_
ptrthis     #syscall ltkt,ptrthis_
tkkcmd      #syscall ltkt,tkkcmd_
tkkprnt     #syscall ltkt,tkkprnt_
settkenv    #syscall ltkt,settkenv_
         .byte $ff ;kernal link table terminator

;---------------------------------------
;i2c.lib.r guarded entry points. Raw JMP high bytes are
;patched at runtime by radioinit with the
;page returned from loadlib.
        #inc_h "io_i2c"
i2cinit  php
        jsr i2cio_enter
        jsr i2cini_r
        jmp i2cio_done
i2creset php
        sei
        jsr i2cio_enter
        jsr i2crst_r
        jmp i2cio_done
i2cpreprw jmp prep_rw_
i2creadrg php
        sei
        jsr i2cio_enter
        jsr i2crd_r
        jmp i2cio_done
i2cwritrg php
        sei
        jsr i2cio_enter
        jsr i2cwr_r
        jmp i2cio_done

i2cio_enter
        pha
        lda procreg
        and #7
        sta i2cio_mapping
        lda procreg
        and #$f8
        ora #5
        sta procreg
        pla
        rts

i2cio_done
        pha
        lda procreg
        and #$f8
        ora i2cio_mapping
        sta procreg
        pla
        plp
        ora #0
        rts

i2cini_r jmp $0000
i2crst_r jmp reset_
i2crd_r  jmp readreg_
i2cwr_r  jmp writreg_
i2cio_mapping .byte 0

;path.lib jump table. High bytes are patched at
;runtime by init with the page from loadlib.
        #inc_h "path"
plsetnm   jmp setname_
plpthad   jmp pathadd_
plgopa    jmp gopath_
