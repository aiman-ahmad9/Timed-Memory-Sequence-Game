INCLUDE Irvine32.inc

; ==========================================================
; Simon Says — MASM 32-bit with Irvine32
; ==========================================================
Beep PROTO STDCALL, dwFreq:DWORD, dwDuration:DWORD

MAX_PLAYERS       EQU 5
WIN_ROUNDS        EQU 3
INPUT_RECORD_SIZE EQU 20

.data
; -------------------------
; Core Sequence Data
; -------------------------
sequence        BYTE  100 DUP(?)
userInput       BYTE  100 DUP(?)
seqLength       DWORD 1

; -------------------------
; Game State
; -------------------------
lives           DWORD 3
score           DWORD 0
streak          DWORD 0
maxStreak       DWORD 0
flashDelay      DWORD 800
inputReady      DWORD 0
inputTimeLimit  DWORD 10000
inputsLeft      DWORD 0
startTime       DWORD 0

; -------------------------
; Mode Flags
; -------------------------
difficulty      DWORD 1         ; 1=Easy  2=Medium  3=Hard
practiceMode    DWORD 0         ; 1=ON
reverseMode     DWORD 0         ; 1=ON

; -------------------------
; Login / Leaderboard
; -------------------------
username        BYTE  32 DUP(0)
leaderboard     DWORD 5  DUP(0)

; -------------------------
; Console Handles
; -------------------------
consoleHandle   DWORD 0
consoleInHandle DWORD 0
audioReady      DWORD 0

; CONSOLE_CURSOR_INFO struct (hides cursor)
cursorInfo      DWORD 1
                DWORD 0

; -------------------------
; Input Record Buffer
; -------------------------
inputRecord     BYTE 20 DUP(0)
eventsRead      DWORD 0

; -------------------------
; LED Strings
; -------------------------
led_red_on      BYTE  " [  RED   ] ", 0
led_blue_on     BYTE  " [  BLUE  ] ", 0
led_green_on    BYTE  " [ GREEN  ] ", 0
led_yellow_on   BYTE  " [ YELLOW ] ", 0
led_red_dim     BYTE  " [  RED   ] ", 0
led_blue_dim    BYTE  " [  BLUE  ] ", 0
led_green_dim   BYTE  " [ GREEN  ] ", 0
led_yellow_dim  BYTE  " [ YELLOW ] ", 0

; -------------------------
; Scoreboard Labels
; -------------------------
str_score_lbl   BYTE "Score: ", 0
str_lives_lbl   BYTE "Lives: ", 0
str_streak_lbl  BYTE "Streak: ", 0
str_level_lbl   BYTE "Level: ", 0
str_infinity    BYTE 0ECh, 0

; -------------------------
; Username Prompt
; -------------------------
usernamePrompt1 BYTE "+==================================+", 0Dh, 0Ah, 0
usernamePrompt2 BYTE "|     Enter your username:         |", 0Dh, 0Ah, 0
usernamePrompt3 BYTE "+==================================+", 0Dh, 0Ah, 0

; -------------------------
; Start Screen
; -------------------------
str_title1      BYTE "+==================================+", 0
str_title2      BYTE "|        SIMON SAYS - MASM         |", 0
str_title3      BYTE "+==================================+", 0
str_welcome     BYTE "Welcome, ", 0
str_controls1   BYTE "1 = Red       2 = Blue", 0
str_controls2   BYTE "3 = Green     4 = Yellow", 0
str_start       BYTE "Press any key to start...", 0
str_easy        BYTE "Easy", 0
str_medium      BYTE "Medium", 0
str_hard        BYTE "Hard", 0
str_practice    BYTE "[Practice Mode ON]", 0
str_reverse     BYTE "[Reverse Mode ON]", 0

; -------------------------
; End Screens
; -------------------------
str_gameover    BYTE "================================", 0
str_gameover2   BYTE "          GAME  OVER            ", 0
str_gameover3   BYTE "================================", 0
str_winner      BYTE "================================", 0
str_winner2     BYTE "          YOU  WIN!             ", 0
str_winner3     BYTE "================================", 0
str_final_score BYTE "Final Score  : ", 0
str_max_streak  BYTE "Max Streak   : ", 0
str_leaderboard BYTE "--- Top 5 Leaderboard ---", 0
str_entry       BYTE "  #", 0
str_colon       BYTE " : ", 0
str_anykey      BYTE "Press any key to continue...", 0
str_play_again  BYTE "  Play again? (Y/N): ", 0
str_goodbye     BYTE "  Thanks for playing! Goodbye.", 0

; -------------------------
; Difficulty Menu
; -------------------------
str_diff_title  BYTE "+==================================+", 0
str_diff_title2 BYTE "|        SELECT DIFFICULTY         |", 0
str_diff_title3 BYTE "+==================================+", 0
str_diff_opt1   BYTE "  [1]  Easy   - 5 lives, slow", 0
str_diff_opt2   BYTE "  [2]  Medium - 3 lives, normal", 0
str_diff_opt3   BYTE "  [3]  Hard   - 2 lives, fast", 0
str_diff_pick   BYTE "Press 1, 2, or 3: ", 0

; -------------------------
; Mode Menu
; -------------------------
str_mode_title  BYTE "+==================================+", 0
str_mode_title2 BYTE "|        SELECT GAME MODE          |", 0
str_mode_title3 BYTE "+==================================+", 0
str_mode_opt1   BYTE "  [1]  Normal Mode", 0
str_mode_info3  BYTE "  (Classic Simon Says)", 0
str_mode_opt2   BYTE "  [2]  Reverse Mode", 0
str_mode_info   BYTE "  (Repeat sequence backwards)", 0
str_mode_opt3   BYTE "  [3]  Practice Mode", 0
str_mode_info2  BYTE "  (Infinite lives)", 0
str_mode_pick   BYTE "Press 1, 2, or 3: ", 0

; -------------------------
; In-Game Messages
; -------------------------
str_your_turn   BYTE "Your turn! Enter the sequence.", 0
str_input_cue   BYTE "Input ", 0
str_slash       BYTE " of ", 0
str_time_left   BYTE "Time: ", 0
str_seconds     BYTE "s  ", 0
str_input_ok    BYTE "  Correct! Well done!         ", 0
str_wrong_msg   BYTE "  Wrong! Try again.           ", 0
str_timeout_msg BYTE "  Too slow!                   ", 0

; -------------------------
; Clear Strings
; -------------------------
str_clear_msg   BYTE "                                                                                                                        ", 0

lbRow           BYTE 11

; -------------------------
; File Handling
; -------------------------
filename      BYTE "leaderboard.csv", 0
fileHandle    DWORD 0
bytesRead     DWORD 0
bytesWritten  DWORD 0
fileBuffer    BYTE 1024 DUP(0)
lbCount       DWORD 0
lbNames       BYTE 192 DUP(0)
lbScores      DWORD 6 DUP(0)
tempBuffer    BYTE 16 DUP(0)


.code

; ==========================================================
; MAIN
; ==========================================================
main PROC
    call Randomize

    INVOKE GetStdHandle, -11
    mov consoleHandle, eax
    INVOKE SetConsoleCursorInfo, consoleHandle, ADDR cursorInfo

    INVOKE GetStdHandle, -10
    mov consoleInHandle, eax

    call WarmupAudio
    call GetUsername

RestartGame:
    call ShowDifficultyMenu
    call ShowModeMenu
    call SetDifficulty
    call ResetGame
    call GenerateSequence
    call ShowStartScreen

GameLoop:
    call CalcInputTime
    call DrawScoreboard
    call DisplaySequence
    call GetUserInput
    call ValidateInput

    cmp eax, 1
    je  CorrectPath
    cmp eax, 2
    je  TimeoutPath
    jmp FailPath

CorrectPath:
    call HandleSuccess
    call ShowCorrect
    call CheckWinCondition
    cmp eax, 1
    je  GameWon
    call UpdateSequence
    jmp GameLoop

TimeoutPath:
    call HandleFailure
    cmp practiceMode, 1
    je  GameLoop
    cmp lives, 0
    jg  GameLoop
    jmp GameOver

FailPath:
    call ShowWrong
    call HandleFailure
    cmp practiceMode, 1
    je  GameLoop
    cmp lives, 0
    jg  GameLoop
    jmp GameOver

GameOver:
    call UpdateLeaderboard
    mov eax, 0
    call ShowMessage
    call PlayAgain
    cmp eax, 1
    je  RestartGame
    jmp ExitGame

GameWon:
    call UpdateLeaderboard
    mov eax, 1
    call ShowMessage
    call PlayAgain
    cmp eax, 1
    je  RestartGame
    jmp ExitGame

ExitGame:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    exit
main ENDP


; ===========================================================
; MEMBER 1 - Core Game Engine + Difficulty
; ===========================================================

; ----------------------------------------------------------
; GenerateSequence
; Places one random value (1-4) into sequence[0]
; Called once at game start
; ----------------------------------------------------------
GenerateSequence PROC
    mov eax, 4
    call RandomRange
    inc eax
    mov sequence[0], al
    ret
GenerateSequence ENDP

; ----------------------------------------------------------
; UpdateSequence
; Appends one new random value (1-4) to sequence[]
; Increments seqLength, then calls UpdateDifficulty
; ----------------------------------------------------------
UpdateSequence PROC
    mov eax, 4
    call RandomRange
    inc eax

    mov edi, OFFSET sequence
    add edi, seqLength
    mov [edi], al

    inc seqLength
    call UpdateDifficulty
    ret
UpdateSequence ENDP

; ----------------------------------------------------------
; UpdateDifficulty
; Decrements flashDelay by 50ms, clamps to 200ms minimum
; ----------------------------------------------------------
UpdateDifficulty PROC
    sub flashDelay, 50
    cmp flashDelay, 200
    jge DelayOkay
    mov flashDelay, 200
DelayOkay:
    ret
UpdateDifficulty ENDP

; ----------------------------------------------------------
; ResetGame
; Resets all game state variables to starting values
; ----------------------------------------------------------
ResetGame PROC
    mov seqLength, 1
    mov score, 0
    mov streak, 0
    mov maxStreak, 0

    mov edi, OFFSET sequence
    mov al, 0
    mov ecx, 100
    rep stosb

    mov edi, OFFSET userInput
    mov al, 0
    mov ecx, 100
    rep stosb

    call SetDifficulty
    ret
ResetGame ENDP

; ----------------------------------------------------------
; SetDifficulty
; Sets lives and flashDelay based on difficulty variable
; Easy=1: 5 lives, 900ms | Medium=2: 3 lives, 800ms | Hard=3: 2 lives, 600ms
; ----------------------------------------------------------
SetDifficulty PROC
    cmp difficulty, 1
    jne TryMedium
    mov lives, 5
    mov flashDelay, 900
    jmp DiffDone

TryMedium:
    cmp difficulty, 2
    jne TryHard
    mov lives, 3
    mov flashDelay, 800
    jmp DiffDone

TryHard:
    mov lives, 2
    mov flashDelay, 600

DiffDone:
    ret
SetDifficulty ENDP

; ----------------------------------------------------------
; CheckWinCondition
; Returns EAX=1 if seqLength >= WIN_ROUNDS, else EAX=0
; ----------------------------------------------------------
CheckWinCondition PROC
    cmp seqLength, WIN_ROUNDS
    jl  NotWon
    mov eax, 1
    jmp WinDone
NotWon:
    mov eax, 0
WinDone:
    ret
CheckWinCondition ENDP

; ----------------------------------------------------------
; CalcInputTime
; Sets inputTimeLimit based on difficulty and seqLength
; Easy: 12000 + seqLength*1000ms
; Medium: 10000 + seqLength*1000ms
; Hard: 7000 + seqLength*1000ms
; ----------------------------------------------------------
CalcInputTime PROC USES eax ebx
    cmp difficulty, 1
    jne CalcMed
    mov eax, 12000
    jmp CalcAdd

CalcMed:
    cmp difficulty, 2
    jne CalcHard
    mov eax, 10000
    jmp CalcAdd

CalcHard:
    mov eax, 7000

CalcAdd:
    mov ebx, seqLength
    imul ebx, 1000
    add eax, ebx
    mov inputTimeLimit, eax
    ret
CalcInputTime ENDP


; ==========================================================
; MEMBER 2 - Display + Sound + Feedback System
; ==========================================================

; ----------------------------------------------------------
; ClearScreen
; Guaranteed full screen clear — replaces Clrscr everywhere
; Writes spaces to 50 rows then homes cursor
; ----------------------------------------------------------
ClearScreen PROC USES eax ebx edx
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov ebx, 0
ClearScreenLoop:
    mov dl, 0
    mov dh, bl
    call Gotoxy
    mov edx, OFFSET str_clear_msg
    call WriteString
    inc ebx
    cmp ebx, 50
    jl  ClearScreenLoop
    mov dl, 0
    mov dh, 0
    call Gotoxy
    ret
ClearScreen ENDP

; ----------------------------------------------------------
; WarmupAudio
; Fires an inaudible beep to initialize Windows audio driver
; Call once at startup — prevents first-run beep lag
; ----------------------------------------------------------
WarmupAudio PROC USES eax
    cmp audioReady, 1
    je  WarmupDone
    INVOKE Beep, 37, 1
    mov audioReady, 1
WarmupDone:
    ret
WarmupAudio ENDP

; ----------------------------------------------------------
; PlaySound
; Input: AL = button number (1-4)
; Plays a distinct tone per button
; ----------------------------------------------------------
PlaySound PROC USES eax
    cmp al, 1
    je  SND_Red
    cmp al, 2
    je  SND_Blue
    cmp al, 3
    je  SND_Green
    cmp al, 4
    je  SND_Yellow
    jmp SND_Done
SND_Red:
    INVOKE Beep, 400, 50
    jmp SND_Done
SND_Blue:
    INVOKE Beep, 600, 50
    jmp SND_Done
SND_Green:
    INVOKE Beep, 800, 50
    jmp SND_Done
SND_Yellow:
    INVOKE Beep, 1000, 50
SND_Done:
    ret
PlaySound ENDP

; ----------------------------------------------------------
; DrawLED
; Input: AL = button number (1-4)
; Draws the LED with bright colored background
; 1=Red  2=Blue  3=Green  4=Yellow
; ----------------------------------------------------------
DrawLED PROC
    movzx eax, al

    cmp eax, 1
    je  LED_Red
    cmp eax, 2
    je  LED_Blue
    cmp eax, 3
    je  LED_Green
    cmp eax, 4
    je  LED_Yellow
    jmp LED_Done

LED_Red:
    mov dl, 10
    mov dh, 5
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0CFh
    mov edx, OFFSET led_red_on
    call WriteString
    jmp LED_Done

LED_Blue:
    mov dl, 25
    mov dh, 5
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 09Fh
    mov edx, OFFSET led_blue_on
    call WriteString
    jmp LED_Done

LED_Green:
    mov dl, 10
    mov dh, 9
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0AFh
    mov edx, OFFSET led_green_on
    call WriteString
    jmp LED_Done

LED_Yellow:
    mov dl, 25
    mov dh, 9
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0EFh
    mov edx, OFFSET led_yellow_on
    call WriteString

LED_Done:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    ret
DrawLED ENDP

; ----------------------------------------------------------
; ClearLED
; Input: AL = button number (1-4)
; Redraws the LED in dim color (off state)
; ----------------------------------------------------------
ClearLED PROC
    movzx eax, al

    cmp eax, 1
    je  CLR_Red
    cmp eax, 2
    je  CLR_Blue
    cmp eax, 3
    je  CLR_Green
    cmp eax, 4
    je  CLR_Yellow
    jmp CLR_Done

CLR_Red:
    mov dl, 10
    mov dh, 5
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov edx, OFFSET led_red_dim
    call WriteString
    jmp CLR_Done

CLR_Blue:
    mov dl, 25
    mov dh, 5
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov edx, OFFSET led_blue_dim
    call WriteString
    jmp CLR_Done

CLR_Green:
    mov dl, 10
    mov dh, 9
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov edx, OFFSET led_green_dim
    call WriteString
    jmp CLR_Done

CLR_Yellow:
    mov dl, 25
    mov dh, 9
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov edx, OFFSET led_yellow_dim
    call WriteString

CLR_Done:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    ret
ClearLED ENDP

; ----------------------------------------------------------
; DisplaySequence
; Shows the full sequence — each LED flashes on then off
; Uses flashDelay for on-duration, 200ms gap between flashes
; ----------------------------------------------------------
DisplaySequence PROC USES eax ecx esi
    call ClearScreen
    call DrawScoreboard

    mov al, 1
    call ClearLED
    mov al, 2
    call ClearLED
    mov al, 3
    call ClearLED
    mov al, 4
    call ClearLED

    INVOKE Sleep, 600

    mov esi, 0
    mov ecx, seqLength

FlashLoop:
    mov al, sequence[esi]
    push ecx
    push esi

    call DrawLED
    INVOKE Sleep, flashDelay

    push eax
    mov al, sequence[esi]
    call ClearLED
    pop eax

    INVOKE Sleep, 200

    pop esi
    pop ecx
    inc esi
    loop FlashLoop
    ret
DisplaySequence ENDP

; ----------------------------------------------------------
; DrawScoreboard
; Prints score, lives, streak, and level on row 1
; Lives shows INF symbol when practiceMode is ON
; ----------------------------------------------------------
DrawScoreboard PROC USES eax edx
    mov dl, 1
    mov dh, 1
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_score_lbl
    call WriteString
    mov eax, score
    call WriteDec

    mov dl, 20
    mov dh, 1
    call Gotoxy
    mov edx, OFFSET str_lives_lbl
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch

    cmp practiceMode, 1
    je  ShowInfinity
    mov eax, lives
    call WriteDec
    jmp LivesDone
ShowInfinity:
    mov edx, OFFSET str_infinity
    call WriteString

LivesDone:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov dl, 35
    mov dh, 1
    call Gotoxy
    mov edx, OFFSET str_streak_lbl
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Eh
    mov eax, streak
    call WriteDec

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov dl, 50
    mov dh, 1
    call Gotoxy
    mov edx, OFFSET str_level_lbl
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov eax, seqLength
    call WriteDec

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    ret
DrawScoreboard ENDP

; ----------------------------------------------------------
; ShowInputPrompt
; Input: EBX = milliseconds remaining
; Displays current input index, total, and countdown timer
; ----------------------------------------------------------
ShowInputPrompt PROC USES eax ebx ecx edx
    mov dl, 1
    mov dh, 14
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_your_turn
    call WriteString

    mov dl, 1
    mov dh, 15
    call Gotoxy
    mov edx, OFFSET str_input_cue
    call WriteString
    mov eax, inputReady
    inc eax
    call WriteDec
    mov edx, OFFSET str_slash
    call WriteString
    mov eax, seqLength
    call WriteDec

    mov dl, 1
    mov dh, 16
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Eh
    mov edx, OFFSET str_time_left
    call WriteString
    mov eax, ebx
    xor edx, edx
    mov ecx, 1000
    div ecx
    call WriteDec
    mov edx, OFFSET str_seconds
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    ret
ShowInputPrompt ENDP

; ----------------------------------------------------------
; ShowOKCue
; Input: AL = button number just pressed
; Briefly flashes the LED on then off as visual feedback
; ----------------------------------------------------------
ShowOKCue PROC
    push eax
    call DrawLED
    INVOKE Sleep, 150
    pop eax
    call ClearLED
    ret
ShowOKCue ENDP

; ----------------------------------------------------------
; ShowCorrect
; Displays green correct message for 1 second then clears
; ----------------------------------------------------------
ShowCorrect PROC USES eax edx
    mov dl, 1
    mov dh, 18
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov edx, OFFSET str_input_ok
    call WriteString
    INVOKE Sleep, 1000
    mov dl, 1
    mov dh, 18
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_clear_msg
    call WriteString
    ret
ShowCorrect ENDP

; ----------------------------------------------------------
; ShowWrong
; Displays red wrong message for 1 second then clears
; ----------------------------------------------------------
ShowWrong PROC USES eax edx
    mov dl, 1
    mov dh, 18
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch
    mov edx, OFFSET str_wrong_msg
    call WriteString
    INVOKE Sleep, 1000
    mov dl, 1
    mov dh, 18
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_clear_msg
    call WriteString
    ret
ShowWrong ENDP

; ----------------------------------------------------------
; ShowStartScreen
; Title banner, username, controls, difficulty, mode flags
; Waits for keypress before returning
; ----------------------------------------------------------
ShowStartScreen PROC USES eax edx
    call ClearScreen

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Bh
    mov dl, 20
    mov dh, 2
    call Gotoxy
    mov edx, OFFSET str_title1
    call WriteString

    mov dl, 20
    mov dh, 3
    call Gotoxy
    mov edx, OFFSET str_title2
    call WriteString

    mov dl, 20
    mov dh, 4
    call Gotoxy
    mov edx, OFFSET str_title3
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov dl, 20
    mov dh, 6
    call Gotoxy
    mov edx, OFFSET str_welcome
    call WriteString
    mov edx, OFFSET username
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Eh
    mov dl, 20
    mov dh, 8
    call Gotoxy
    mov edx, OFFSET str_controls1
    call WriteString

    mov dl, 20
    mov dh, 9
    call Gotoxy
    mov edx, OFFSET str_controls2
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov dl, 20
    mov dh, 11
    call Gotoxy
    mov edx, OFFSET str_level_lbl
    call WriteString

    cmp difficulty, 1
    je  ShowEasy
    cmp difficulty, 2
    je  ShowMedium
    jmp ShowHard
ShowEasy:
    mov edx, OFFSET str_easy
    call WriteString
    jmp ShowMode
ShowMedium:
    mov edx, OFFSET str_medium
    call WriteString
    jmp ShowMode
ShowHard:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch
    mov edx, OFFSET str_hard
    call WriteString

ShowMode:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Dh
    mov dl, 20
    mov dh, 12
    call Gotoxy
    cmp practiceMode, 1
    jne CheckReverse
    mov edx, OFFSET str_practice
    call WriteString

CheckReverse:
    cmp reverseMode, 1
    jne ShowPrompt
    mov dl, 20
    mov dh, 13
    call Gotoxy
    mov edx, OFFSET str_reverse
    call WriteString

ShowPrompt:
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov dl, 20
    mov dh, 15
    call Gotoxy
    mov edx, OFFSET str_start
    call WriteString
    call ReadChar

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    ret
ShowStartScreen ENDP

; ----------------------------------------------------------
; ShowMessage
; Full end screen — win or game over, stats, leaderboard
; Input: EAX = 1 (win) or 0 (game over)
; ----------------------------------------------------------
ShowMessage PROC USES eax ebx ecx edx esi
    push eax
    call ClearScreen
    pop eax
    cmp eax, 1
    je  ShowWin

ShowGameOver:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch
    mov dl, 20
    mov dh, 3
    call Gotoxy
    mov edx, OFFSET str_gameover
    call WriteString
    mov dl, 20
    mov dh, 4
    call Gotoxy
    mov edx, OFFSET str_gameover2
    call WriteString
    mov dl, 20
    mov dh, 5
    call Gotoxy
    mov edx, OFFSET str_gameover3
    call WriteString
    jmp ShowStats

ShowWin:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov dl, 20
    mov dh, 3
    call Gotoxy
    mov edx, OFFSET str_winner
    call WriteString
    mov dl, 20
    mov dh, 4
    call Gotoxy
    mov edx, OFFSET str_winner2
    call WriteString
    mov dl, 20
    mov dh, 5
    call Gotoxy
    mov edx, OFFSET str_winner3
    call WriteString

ShowStats:
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh

    mov dl, 20
    mov dh, 7
    call Gotoxy
    mov edx, OFFSET str_final_score
    call WriteString
    mov eax, score
    call WriteDec

    mov dl, 20
    mov dh, 8
    call Gotoxy
    mov edx, OFFSET str_max_streak
    call WriteString
    mov eax, maxStreak
    call WriteDec

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Eh
    mov dl, 20
    mov dh, 10
    call Gotoxy
    mov edx, OFFSET str_leaderboard
    call WriteString

    mov ecx, lbCount
    cmp ecx, 0
    je  SkipLeader
    xor esi, esi
    mov lbRow, 11

LeaderLoop:
    push ecx
    mov dl, 20
    mov dh, lbRow
    call Gotoxy

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_entry
    call WriteString
    mov eax, esi
    inc eax
    call WriteDec
    mov edx, OFFSET str_colon
    call WriteString

    mov eax, esi
    shl eax, 5
    lea edi, lbNames[eax]

PrintName:
    mov al, [edi]
    cmp al, 0
    je  PrintSpace
    call WriteChar
    inc edi
    jmp PrintName

PrintSpace:
    mov al, ' '
    call WriteChar

    mov eax, lbScores[esi*4]
    call WriteDec

    inc lbRow
    inc esi
    pop ecx
    loop LeaderLoop

SkipLeader:
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov dl, 20
    mov dh, 19
    call Gotoxy
    mov edx, OFFSET str_anykey
    call WriteString
    call ReadChar

    mov dl, 20
    mov dh, 19
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_clear_msg
    call WriteString

    ret
ShowMessage ENDP

; ----------------------------------------------------------
; PlayAgain
; Asks player Y/N to play again
; Returns EAX = 1 (yes) or 0 (no)
; ----------------------------------------------------------
PlayAgain PROC USES edx
    mov dl, 20
    mov dh, 15
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET str_play_again
    call WriteString

    INVOKE FlushConsoleInputBuffer, consoleInHandle

PALoop:
    call ReadChar
    cmp al, 'y'
    je  PA_Yes
    cmp al, 'Y'
    je  PA_Yes
    cmp al, 'n'
    je  PA_No
    cmp al, 'N'
    je  PA_No
    jmp PALoop

PA_Yes:
    call ClearScreen
    mov eax, 1
    ret

PA_No:
    mov dl, 20
    mov dh, 16
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov edx, OFFSET str_goodbye
    call WriteString
    INVOKE Sleep, 1500
    call ClearScreen
    mov eax, 0
    ret
PlayAgain ENDP

; ----------------------------------------------------------
; ShowDifficultyMenu
; Displays difficulty options, reads 1/2/3, sets difficulty
; ----------------------------------------------------------
ShowDifficultyMenu PROC USES eax edx
    call ClearScreen

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Bh
    mov dl, 20
    mov dh, 3
    call Gotoxy
    mov edx, OFFSET str_diff_title
    call WriteString
    mov dl, 20
    mov dh, 4
    call Gotoxy
    mov edx, OFFSET str_diff_title2
    call WriteString
    mov dl, 20
    mov dh, 5
    call Gotoxy
    mov edx, OFFSET str_diff_title3
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov dl, 20
    mov dh, 8
    call Gotoxy
    mov edx, OFFSET str_diff_opt1
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Eh
    mov dl, 20
    mov dh, 10
    call Gotoxy
    mov edx, OFFSET str_diff_opt2
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch
    mov dl, 20
    mov dh, 12
    call Gotoxy
    mov edx, OFFSET str_diff_opt3
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov dl, 20
    mov dh, 15
    call Gotoxy
    mov edx, OFFSET str_diff_pick
    call WriteString

    INVOKE FlushConsoleInputBuffer, consoleInHandle

DiffReadLoop:
    call ReadChar
    cmp al, '1'
    je  DiffEasy
    cmp al, '2'
    je  DiffMedium
    cmp al, '3'
    je  DiffHard
    jmp DiffReadLoop

DiffEasy:
    mov difficulty, 1
    jmp DiffMenuDone
DiffMedium:
    mov difficulty, 2
    jmp DiffMenuDone
DiffHard:
    mov difficulty, 3
DiffMenuDone:
    ret
ShowDifficultyMenu ENDP

; ----------------------------------------------------------
; ShowModeMenu
; Lets player choose Normal (1), Reverse (2), or Practice (3)
; Resets both flags then sets the selected one
; ----------------------------------------------------------
ShowModeMenu PROC USES eax edx
    call ClearScreen

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Bh
    mov dl, 20
    mov dh, 3
    call Gotoxy
    mov edx, OFFSET str_mode_title
    call WriteString
    mov dl, 20
    mov dh, 4
    call Gotoxy
    mov edx, OFFSET str_mode_title2
    call WriteString
    mov dl, 20
    mov dh, 5
    call Gotoxy
    mov edx, OFFSET str_mode_title3
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov dl, 20
    mov dh, 8
    call Gotoxy
    mov edx, OFFSET str_mode_opt1
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov dl, 20
    mov dh, 9
    call Gotoxy
    mov edx, OFFSET str_mode_info3
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Eh
    mov dl, 20
    mov dh, 10
    call Gotoxy
    mov edx, OFFSET str_mode_opt2
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov dl, 20
    mov dh, 11
    call Gotoxy
    mov edx, OFFSET str_mode_info
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch
    mov dl, 20
    mov dh, 12
    call Gotoxy
    mov edx, OFFSET str_mode_opt3
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 08h
    mov dl, 20
    mov dh, 13
    call Gotoxy
    mov edx, OFFSET str_mode_info2
    call WriteString

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov dl, 20
    mov dh, 15
    call Gotoxy
    mov edx, OFFSET str_mode_pick
    call WriteString

    INVOKE FlushConsoleInputBuffer, consoleInHandle

ModeReadLoop:
    call ReadChar
    cmp al, '1'
    je  ModeNormal
    cmp al, '2'
    je  ModeReverse
    cmp al, '3'
    je  ModePractice
    jmp ModeReadLoop

ModeNormal:
    mov reverseMode, 0
    mov practiceMode, 0
    jmp ModeMenuDone
ModeReverse:
    mov reverseMode, 1
    mov practiceMode, 0
    jmp ModeMenuDone
ModePractice:
    mov practiceMode, 1
    mov reverseMode, 0
ModeMenuDone:
    ret
ShowModeMenu ENDP


; ==========================================================
; MEMBER 3 - Input + Validation + Game Mechanics
; ==========================================================

; ----------------------------------------------------------
; GetUsername
; Prompts for username and reads into username buffer
; ----------------------------------------------------------
GetUsername PROC
    pushad
    call ClearScreen

    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ah
    mov dl, 20
    mov dh, 3
    call Gotoxy
    mov edx, OFFSET usernamePrompt1
    call WriteString
    mov dl, 20
    mov dh, 4
    call Gotoxy
    mov edx, OFFSET usernamePrompt2
    call WriteString
    mov dl, 20
    mov dh, 5
    call Gotoxy
    mov edx, OFFSET usernamePrompt3
    call WriteString

    mov dl, 20
    mov dh, 7
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    mov edx, OFFSET username
    mov ecx, SIZEOF username
    call ReadString
    popad
    ret
GetUsername ENDP

; ----------------------------------------------------------
; GetUserInput
; Reads seqLength keypresses with a shared countdown timer
; Uses PeekConsoleInput for non-blocking key detection
; Stores numeric values (1-4) in userInput[]
; Stores 0 as timeout marker if time expires
; ----------------------------------------------------------
GetUserInput PROC
    pushad

    INVOKE FlushConsoleInputBuffer, consoleInHandle

    push edi
    push ecx
    mov edi, OFFSET userInput
    mov al, 0
    mov ecx, 100
    rep stosb
    pop ecx
    pop edi

    mov esi, 0
    mov ecx, seqLength
    mov [inputsLeft], ecx

    INVOKE GetTickCount
    mov startTime, eax

next_key:
    mov inputReady, esi

poll_loop:
    INVOKE GetTickCount
    sub eax, startTime
    cmp eax, inputTimeLimit
    jge key_timeout

    mov ebx, inputTimeLimit
    sub ebx, eax
    add ebx, 500
    call ShowInputPrompt

    INVOKE PeekConsoleInput, consoleInHandle, ADDR inputRecord, 1, ADDR eventsRead
    cmp eventsRead, 0
    je  poll_loop

    INVOKE ReadConsoleInput, consoleInHandle, ADDR inputRecord, 1, ADDR eventsRead

    movzx eax, word ptr inputRecord[0]
    cmp eax, 1
    jne poll_loop

    mov eax, dword ptr inputRecord[4]
    cmp eax, 1
    jne poll_loop

    movzx eax, word ptr inputRecord[10]
    cmp eax, 31h
    jl  poll_loop
    cmp eax, 34h
    jg  poll_loop

    sub eax, 30h
    jmp got_valid_key

key_timeout:
    mov byte ptr [userInput + esi], 0
    mov dl, 1
    mov dh, 16
    call Gotoxy
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Ch
    mov edx, OFFSET str_timeout_msg
    call WriteString
    INVOKE SetConsoleTextAttribute, consoleHandle, 0Fh
    INVOKE Sleep, 800
    jmp input_done

got_valid_key:
    mov [userInput + esi], al
    inc esi
    mov inputReady, esi
    call ShowOKCue
    call PlaySound
    dec [inputsLeft]
    cmp [inputsLeft], 0
    jg  next_key

input_done:
    popad
    ret
GetUserInput ENDP

; ----------------------------------------------------------
; ValidateInput
; Compares userInput[] against sequence[] for seqLength bytes
; Handles normal and reverse mode comparison
; Returns: EAX=1 (match), EAX=0 (mismatch), EAX=2 (timeout)
; ----------------------------------------------------------
ValidateInput PROC USES esi ecx edx ebx
    mov esi, 0
    mov ecx, seqLength

    cmp reverseMode, 0
    jne ValidateReverse

ValidateNormal:
    mov al, [userInput + esi]
    cmp al, 0
    je  timeout_result
    mov bl, [sequence + esi]
    cmp al, bl
    jne fail
    inc esi
    loop ValidateNormal
    mov eax, 1
    jmp done

ValidateReverse:
    mov al, [userInput + esi]
    cmp al, 0
    je  timeout_result
    mov edx, seqLength
    dec edx
    sub edx, esi
    mov bl, [sequence + edx]
    cmp al, bl
    jne fail
    inc esi
    loop ValidateReverse
    mov eax, 1
    jmp done

timeout_result:
    mov eax, 2
    jmp done

fail:
    mov eax, 0

done:
    ret
ValidateInput ENDP

; ----------------------------------------------------------
; HandleSuccess
; Increments score and streak
; Updates maxStreak if current streak exceeds it
; Awards +2 bonus score every 3 consecutive correct rounds
; ----------------------------------------------------------
HandleSuccess PROC USES edx eax ebx
    inc score
    inc streak

    mov eax, streak
    cmp eax, maxStreak
    jle noUpdate
    mov maxStreak, eax

noUpdate:
    xor edx, edx
    mov eax, streak
    mov ebx, 3
    div ebx
    cmp edx, 0
    jne noBonus
    add score, 2

noBonus:
    ret
HandleSuccess ENDP

; ----------------------------------------------------------
; HandleFailure
; Resets streak to 0
; Decrements lives unless practiceMode is ON
; ----------------------------------------------------------
HandleFailure PROC
    mov streak, 0
    cmp practiceMode, 1
    je  FailDone
    cmp lives, 0
    jle FailDone
    dec lives
FailDone:
    ret
HandleFailure ENDP

; ----------------------------------------------------------
; UpdateLeaderboard
; Reads leaderboard.csv, adds current player, sorts top 5
; Handles duplicate usernames — only updates if score is higher
; Writes sorted results back to leaderboard.csv
; ----------------------------------------------------------
UpdateLeaderboard PROC
    pushad

    INVOKE CreateFile, ADDR filename, GENERIC_READ, 0, NULL,
                       OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  file_not_found
    mov fileHandle, eax

    INVOKE ReadFile, fileHandle, ADDR fileBuffer, SIZEOF fileBuffer, ADDR bytesRead, NULL
    INVOKE CloseHandle, fileHandle

    mov esi, OFFSET fileBuffer
    mov ecx, bytesRead
    mov lbCount, 0

parse_loop:
    cmp ecx, 0
    jle parse_done
    cmp lbCount, 5
    jge parse_done

    mov eax, lbCount
    shl eax, 5
    lea edi, lbNames[eax]

copy_name:
    cmp ecx, 0
    jle parse_done
    lodsb
    dec ecx
    cmp al, ','
    je  name_done
    mov [edi], al
    inc edi
    jmp copy_name

name_done:
    mov byte ptr [edi], 0
    xor edx, edx

read_score:
    cmp ecx, 0
    jle store_entry
    lodsb
    dec ecx
    cmp al, 0Dh
    je  read_score
    cmp al, 0Ah
    je  store_entry
    sub al, '0'
    movzx ebx, al
    imul edx, 10
    add edx, ebx
    jmp read_score

store_entry:
    mov eax, lbCount
    mov lbScores[eax*4], edx
    inc lbCount
    jmp parse_loop

parse_done:
    xor esi, esi
    mov ecx, lbCount

check_existing:
    cmp ecx, 0
    jle add_new_player

    mov eax, esi
    shl eax, 5
    lea edi, lbNames[eax]
    push esi
    push ecx
    mov esi, OFFSET username

compare_chars:
    mov al, [esi]
    mov bl, [edi]
    cmp al, bl
    jne no_match
    cmp al, 0
    je  found_match
    inc esi
    inc edi
    jmp compare_chars

no_match:
    pop ecx
    pop esi
    inc esi
    dec ecx
    jmp check_existing

found_match:
    pop ecx
    pop esi
    mov eax, score
    cmp eax, lbScores[esi*4]
    jle skip_update
    mov lbScores[esi*4], eax
skip_update:
    jmp sort_top

add_new_player:
    cmp lbCount, 5
    jge sort_top

    mov edx, lbCount
    mov eax, edx
    shl eax, 5
    lea edi, lbNames[eax]

    push esi
    mov esi, OFFSET username
@@: lodsb
    mov [edi], al
    inc edi
    cmp al, 0
    jne @b
    pop esi

    mov eax, score
    mov lbScores[edx*4], eax
    inc lbCount

sort_top:
    mov ecx, lbCount
    dec ecx
    jle sort_done
outer_sort:
    push ecx
    xor esi, esi
inner_sort:
    mov eax, lbScores[esi*4]
    mov ebx, lbScores[esi*4+4]
    cmp eax, ebx
    jge no_swap

    mov lbScores[esi*4], ebx
    mov lbScores[esi*4+4], eax

    push ecx
    mov eax, esi
    shl eax, 5
    lea edi, lbNames[eax]
    lea edx, [edi + 32]
    mov ecx, 32
swap_bytes:
    mov al, [edi]
    mov bl, [edx]
    mov [edi], bl
    mov [edx], al
    inc edi
    inc edx
    loop swap_bytes
    pop ecx

no_swap:
    inc esi
    dec ecx
    jnz inner_sort
    pop ecx
    loop outer_sort
sort_done:

    cmp lbCount, 5
    jle write_file
    mov lbCount, 5

write_file:
    INVOKE CreateFile, ADDR filename, GENERIC_WRITE, 0, 0,
                       CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, -1
    je  exit_proc
    mov fileHandle, eax
    xor esi, esi

write_loop:
    cmp esi, lbCount
    jge close_all

    mov eax, esi
    shl eax, 5
    lea edi, lbNames[eax]
    xor ecx, ecx
@@: cmp byte ptr [edi+ecx], 0
    je  len_found
    inc ecx
    jmp @b
len_found:
    INVOKE WriteFile, fileHandle, edi, ecx, ADDR bytesWritten, 0

    mov byte ptr fileBuffer, ','
    INVOKE WriteFile, fileHandle, ADDR fileBuffer, 1, ADDR bytesWritten, 0

    mov eax, lbScores[esi*4]
    lea edi, tempBuffer
    add edi, 10
    mov byte ptr [edi], 0
    mov ebx, 10
conv_loop:
    xor edx, edx
    div ebx
    add dl, '0'
    dec edi
    mov [edi], dl
    test eax, eax
    jnz conv_loop

    lea edx, tempBuffer
    add edx, 10
    sub edx, edi
    INVOKE WriteFile, fileHandle, edi, edx, ADDR bytesWritten, 0

    mov word ptr fileBuffer, 0A0Dh
    INVOKE WriteFile, fileHandle, ADDR fileBuffer, 2, ADDR bytesWritten, 0

    inc esi
    jmp write_loop

close_all:
    INVOKE CloseHandle, fileHandle
    jmp exit_proc

file_not_found:
    mov lbCount, 0
    jmp parse_done

exit_proc:
    popad
    ret
UpdateLeaderboard ENDP

END main
