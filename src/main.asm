# =============================================================================
# Campo Minado com Drone - Assembly MIPS (MARS 4.5)
#
# Tabuleiro de 8 linhas (1 a 8) por 16 colunas (A a P): 128 casas, 20 minas.
# Cada casa ocupa 1 byte em dois vetores, guardados linha por linha:
#     indice = linha * 16 + coluna        (linha 0 a 7, coluna 0 a 15)
# Como 16 = 2^4, a conversao usa deslocamentos:
#     linha = indice >> 4     coluna = indice & 15     indice = (linha << 4) + coluna
#
# Jogadas (maiusculas, sem espacos):
#     A1  -> abre a casa A1
#     FA1 -> coloca ou remove bandeira em A1
#     DA1 -> usa o drone no 3x3 em volta de A1 (uma vez por partida)
#     S   -> encerra o jogo
#
# Testes reproduziveis: trocar o valor de "semente" (abaixo) por um numero
# diferente de 0 faz o sorteio das minas ser sempre o mesmo.
# =============================================================================

.data
semente:    .word 0                 # 0 = minas diferentes a cada execucao; outro valor = tabuleiro fixo
mapa:       .byte 0:128             # conteudo da casa: negativo = mina; 0 a 8 = minas vizinhas
estado:     .byte 0:128             # o que o jogador ve: 0 = fechada; 1 = aberta; 2 = bandeira
cabecalho:  .asciiz "\n  A B C D E F G H I J K L M N O P\n"
pede_jogada:  .asciiz "\nJogada (A1 abre, FA1 bandeira, DA1 drone, S sai): "
msg_sair:     .asciiz "Jogo encerrado.\n"
msg_invalida: .asciiz "Jogada invalida\n"
buffer:       .space 16             # texto digitado pelo jogador
minas_prontas: .word 0              # 0 = minas ainda nao sorteadas; 1 = ja sorteadas
msg_perdeu:   .asciiz "\nBOOM! Voce perdeu.\n"
msg_venceu:   .asciiz "\nVoce venceu!\n"
drones:       .word 1               # drones restantes na partida
msg_sem_drone: .asciiz "Drone ja usado\n"

.text
.globl main

# -----------------------------------------------------------------------------
# Laco principal: imprime o tabuleiro, le uma jogada e desvia conforme o tipo.
# Registradores mantidos entre as chamadas (os procedimentos nao alteram $s):
#   $s0 = tipo da jogada (0 abrir, 1 bandeira, 2 drone)
#   $s1 = indice da casa escolhida (0 a 127)
#   $s2 = estado atual dessa casa
# -----------------------------------------------------------------------------
main:
    lw   $a1,semente
    beqz $a1,jogo                   # semente 0: mantem o sorteio aleatorio
    li   $v0,40                     # syscall 40: fixa a semente do gerador 0
    li   $a0,0
    syscall

jogo:
    jal imprimir_tabuleiro

    jal ler_jogada
    bltz $v0,jogada_invalida        # $v0 = -1: formato invalido
    beq  $v0,3,sair                 # $v0 = 3: comando S

    move $s0,$v0
    move $s1,$v1
    lb  $s2,estado($s1)

    beq  $s0,1,jogada_bandeira
    beq  $s0,2,jogada_drone

# Abrir: so uma casa fechada pode ser aberta (aberta ou com bandeira e invalido)
jogada_abrir:
    bnez $s2,jogada_invalida

    lw  $t0,minas_prontas
    bnez $t0,abrir_casa

    move $a0,$s1                    # primeira abertura: sorteia as minas longe dela,
    jal colocar_minas               # entao a primeira jogada nunca perde

    li  $t0,1
    sw  $t0,minas_prontas

abrir_casa:
    li  $t0,1
    sb  $t0,estado($s1)             # marca a casa como aberta
    lb  $t0,mapa($s1)
    bltz $t0,perdeu                 # valor negativo = mina

    jal expandir_e_conferir
    bnez $v0,venceu                 # $v0 = 1: todas as casas seguras abertas
    j   jogo

# Bandeira: alterna entre fechada (0) e bandeira (2); casa aberta e invalido
jogada_bandeira:
    beq  $s2,1,jogada_invalida

    li  $t0,2                       # estava fechada: vira bandeira
    beqz $s2,guardar_bandeira
    li  $t0,0                       # estava com bandeira: volta a ficar fechada

guardar_bandeira:
    sb  $t0,estado($s1)
    j   jogo

# Drone: so depois da primeira abertura e uma vez por partida
jogada_drone:
    lw  $t0,minas_prontas
    beqz $t0,jogada_invalida        # minas ainda nao sorteadas

    lw  $t0,drones
    blez $t0,sem_drone

    addi $t0,$t0,-1                 # gasta o drone
    sw  $t0,drones

    move $a0,$s1
    jal usar_drone

    jal expandir_e_conferir         # casas sem minas vizinhas abertas pelo drone expandem
    bnez $v0,venceu                 # o drone pode abrir as ultimas casas seguras
    j   jogo

sem_drone:
    li  $v0,4
    la  $a0,msg_sem_drone
    syscall
    j   jogo

jogada_invalida:
    li  $v0,4
    la  $a0,msg_invalida
    syscall
    j   jogo

sair:
    li  $v0,4
    la  $a0,msg_sair
    syscall
    j   fim

# Derrota: abre as 128 casas para revelar as minas, imprime e encerra
perdeu:
    li  $t0,0                       # $t0 = indice da casa
    li  $t1,1                       # $t1 = estado "aberta"

perdeu_abrir:
    sb  $t1,estado($t0)
    addi $t0,$t0,1
    blt  $t0,128,perdeu_abrir

    jal imprimir_tabuleiro

    li  $v0,4
    la  $a0,msg_perdeu
    syscall
    j   fim

venceu:
    jal imprimir_tabuleiro

    li  $v0,4
    la  $a0,msg_venceu
    syscall

fim:
    li  $v0,10                      # encerra o programa
    syscall

# -----------------------------------------------------------------------------
# imprimir_tabuleiro
# Imprime o cabecalho das colunas e as 8 linhas do tabuleiro.
# Simbolo de cada casa: # fechada, F bandeira, * mina, . sem minas vizinhas,
# 1 a 8 numero de minas vizinhas.
# Entrada: nenhuma. Saida: nenhuma.
# Usa: $t0 = linha, $t1 = coluna, $t2 = indice da casa, $t3 = valor lido
# -----------------------------------------------------------------------------
imprimir_tabuleiro:
    li  $v0,4
    la  $a0,cabecalho
    syscall

    li  $t0,0
    li  $t2,0

it_linha:
    li  $v0,1                       # numero da linha (1 a 8)
    addi $a0,$t0,1
    syscall

    li  $v0,11
    li  $a0,' '
    syscall

    li  $t1,0

it_coluna:
    lb  $t3,estado($t2)

    li  $a0,'#'
    beqz $t3,it_imprime             # fechada

    li  $a0,'F'
    beq  $t3,2,it_imprime           # bandeira

    lb  $t3,mapa($t2)               # aberta: o simbolo depende do conteudo

    li  $a0,'*'
    bltz $t3,it_imprime             # mina

    li  $a0,'.'
    beqz $t3,it_imprime             # sem minas vizinhas

    addi $a0,$t3,'0'                # 1 a 8: converte o numero em caractere ASCII

it_imprime:
    li  $v0,11
    syscall

    li  $v0,11
    li  $a0,' '
    syscall

    addi $t2,$t2,1
    addi $t1,$t1,1
    blt  $t1,16,it_coluna

    li  $v0,11
    li  $a0,'\n'
    syscall

    addi $t0,$t0,1
    blt  $t0,8,it_linha

    jr  $ra

# -----------------------------------------------------------------------------
# colocar_minas
# Sorteia 20 minas, sem repetir casas e fora do 3x3 em volta da primeira jogada.
# Cada mina recebe -10 e soma 1 em todas as casas do seu 3x3 (inclusive nela
# mesma). Assim os numeros das casas seguras ficam prontos sem outra varredura,
# e a mina continua negativa: -10 + 1 (ela mesma) + ate 8 (vizinhas) <= -1.
# Entrada: $a0 = indice da primeira jogada. Saida: nenhuma.
# Usa: $t0 = primeira jogada, $t1 = minas colocadas, $t3 = casa sorteada,
#      $t5/$t6 = linha/coluna da casa sorteada, $t7/$t8 = deslocamento -1 a 1
# -----------------------------------------------------------------------------
colocar_minas:
    move $t0,$a0                    # guarda a jogada: a syscall 42 sobrescreve $a0
    li  $t1,0

cm_sortear:
    li  $v0,42                      # syscall 42: inteiro aleatorio em [0, $a1)
    li  $a0,0                       # gerador 0
    li  $a1,128
    syscall
    move $t3,$a0

    lb  $t4,mapa($t3)
    bltz $t4,cm_sortear             # ja e mina: sorteia de novo

    srl  $t5,$t3,4                  # linha da casa sorteada
    andi $t6,$t3,15                 # coluna da casa sorteada

    srl  $t7,$t0,4                  # diferenca de linha ate a primeira jogada
    sub  $t7,$t5,$t7
    blt  $t7,-1,cm_longe
    bgt  $t7,1,cm_longe

    andi $t8,$t0,15                 # diferenca de coluna ate a primeira jogada
    sub  $t8,$t6,$t8
    blt  $t8,-1,cm_longe
    bgt  $t8,1,cm_longe

    j   cm_sortear                  # caiu no 3x3 da primeira jogada: sorteia de novo

cm_longe:
    li  $t4,-10                     # o laco abaixo soma 1 nela mesma e ate 8 de vizinhas: no maximo -1
    sb  $t4,mapa($t3)

    li  $t7,-1                      # percorre o 3x3: $t7 = linha -1..1, $t8 = coluna -1..1

cm_linha:
    li  $t8,-1

cm_coluna:
    add  $t9,$t5,$t7                # linha da vizinha
    bltz $t9,cm_pular               # fora do tabuleiro
    bge  $t9,8,cm_pular

    add  $t2,$t6,$t8                # coluna da vizinha
    bltz $t2,cm_pular
    bge  $t2,16,cm_pular

    sll  $t4,$t9,4                  # indice = linha * 16 + coluna
    add  $t4,$t4,$t2
    lb   $t2,mapa($t4)              # lb estende o sinal: minas continuam negativas
    addi $t2,$t2,1
    sb   $t2,mapa($t4)

cm_pular:
    addi $t8,$t8,1
    ble  $t8,1,cm_coluna

    addi $t7,$t7,1
    ble  $t7,1,cm_linha

    addi $t1,$t1,1
    blt  $t1,20,cm_sortear          # repete ate colocar 20 minas

    jr  $ra

# -----------------------------------------------------------------------------
# ler_jogada
# Le a jogada digitada e confere o formato:
#   "A1"  -> abrir      "FA1" -> bandeira      "DA1" -> drone
# A syscall 8 guarda o texto com '\n' no fim. Sem prefixo, o '\n' fica na
# posicao 2 do buffer; com prefixo, a casa comeca na posicao 1.
# Entrada: nenhuma.
# Saida: $v0 = 0 abrir, 1 bandeira, 2 drone, 3 sair, -1 invalida
#        $v1 = indice da casa (linha * 16 + coluna)
# -----------------------------------------------------------------------------
ler_jogada:
    li  $v0,4
    la  $a0,pede_jogada
    syscall

    li  $v0,8                       # syscall 8: le uma linha para o buffer
    la  $a0,buffer
    li  $a1,16
    syscall

    la  $t0,buffer

    lb  $t2,0($t0)                  # "S" sozinho na linha: sair
    bne  $t2,'S',lj_jogada
    lb  $t2,1($t0)
    bne  $t2,'\n',lj_jogada
    li  $v0,3
    jr  $ra

lj_jogada:
    li  $v0,0                       # sem prefixo: abrir

    lb  $t2,2($t0)
    beq  $t2,'\n',lj_casa           # so 2 caracteres: e uma casa sem prefixo

    lb  $t2,0($t0)                  # com prefixo: a casa comeca no caractere seguinte
    addi $t0,$t0,1

    li  $v0,1
    beq  $t2,'F',lj_casa            # bandeira

    li  $v0,2
    beq  $t2,'D',lj_casa            # drone

    j   lj_invalida

lj_casa:
    lb  $t4,0($t0)                  # letra da coluna
    lb  $t5,1($t0)                  # numero da linha
    lb  $t6,2($t0)                  # deve ser o fim da linha

    bne  $t6,'\n',lj_invalida
    blt  $t4,'A',lj_invalida
    bgt  $t4,'P',lj_invalida
    blt  $t5,'1',lj_invalida
    bgt  $t5,'8',lj_invalida

    addi $t4,$t4,-65                # 'A' (65) -> coluna 0
    addi $t5,$t5,-49                # '1' (49) -> linha 0
    sll  $v1,$t5,4                  # indice = linha * 16 + coluna
    add  $v1,$v1,$t4
    jr  $ra

lj_invalida:
    li  $v0,-1
    jr  $ra

# -----------------------------------------------------------------------------
# expandir_e_conferir
# Depois de abrir casas (jogada normal ou drone): faz a abertura em massa e
# confere se o jogador venceu.
# Este procedimento chama outros dois. Cada jal sobrescreve $ra, entao o
# endereco de retorno para o laco principal e guardado na pilha na entrada e
# restaurado antes do jr $ra.
# Entrada: nenhuma.
# Saida: $v0 = 1 se as 108 casas seguras estao abertas (vitoria), 0 se nao.
# -----------------------------------------------------------------------------
expandir_e_conferir:
    addi $sp,$sp,-4                 # reserva uma palavra na pilha
    sw   $ra,0($sp)                 # guarda o endereco de retorno

    jal  abrir_em_massa
    jal  contar_abertas             # $v0 = casas abertas

    li   $t0,108                    # 128 casas - 20 minas = 108 casas seguras
    seq  $v0,$v0,$t0                # $v0 = 1 se abriu todas, 0 se nao

    lw   $ra,0($sp)                 # recupera o endereco de retorno
    addi $sp,$sp,4                  # libera a pilha
    jr   $ra

# -----------------------------------------------------------------------------
# abrir_em_massa
# Para cada casa aberta sem minas vizinhas (valor 0), abre as vizinhas que
# estao fechadas. Casas com bandeira nao sao abertas.
# Repete a varredura inteira enquanto alguma casa nova for aberta ($t1 = 1).
# Entrada: nenhuma. Saida: nenhuma.
# Usa: $t0 = indice da casa, $t1 = abriu alguma casa nesta varredura,
#      $t5/$t6 = linha/coluna, $t7/$t8 = deslocamento -1 a 1
# -----------------------------------------------------------------------------
abrir_em_massa:
    li  $t1,0
    li  $t0,0

am_casa:
    lb  $t2,estado($t0)
    bne  $t2,1,am_proxima_casa      # so casas abertas

    lb  $t2,mapa($t0)
    bnez $t2,am_proxima_casa        # so casas sem minas vizinhas

    srl  $t5,$t0,4
    andi $t6,$t0,15

    li  $t7,-1

am_linha:
    li  $t8,-1

am_coluna:
    add  $t9,$t5,$t7
    bltz $t9,am_pular
    bge  $t9,8,am_pular

    add  $t2,$t6,$t8
    bltz $t2,am_pular
    bge  $t2,16,am_pular

    sll  $t4,$t9,4
    add  $t4,$t4,$t2
    lb   $t3,estado($t4)
    bnez $t3,am_pular               # ja aberta ou com bandeira

    li  $t3,1                       # vizinha de casa 0 nunca e mina, pode abrir direto
    sb  $t3,estado($t4)
    li  $t1,1

am_pular:
    addi $t8,$t8,1
    ble  $t8,1,am_coluna

    addi $t7,$t7,1
    ble  $t7,1,am_linha

am_proxima_casa:
    addi $t0,$t0,1
    blt  $t0,128,am_casa

    bnez $t1,abrir_em_massa         # abriu casas novas: varre de novo
    jr  $ra

# -----------------------------------------------------------------------------
# contar_abertas
# Conta as casas abertas, para detectar a vitoria (108 casas seguras).
# Entrada: nenhuma. Saida: $v0 = numero de casas abertas.
# -----------------------------------------------------------------------------
contar_abertas:
    li  $v0,0
    li  $t0,0

ca_casa:
    lb  $t1,estado($t0)
    bne  $t1,1,ca_proxima

    addi $v0,$v0,1

ca_proxima:
    addi $t0,$t0,1
    blt  $t0,128,ca_casa

    jr  $ra

# -----------------------------------------------------------------------------
# usar_drone
# Revela o 3x3 em volta da casa escolhida, ignorando posicoes fora do
# tabuleiro: casas seguras sao abertas e minas sao marcadas com bandeira.
# Entrada: $a0 = indice da casa central. Saida: nenhuma.
# Usa: $t5/$t6 = linha/coluna do centro, $t7/$t8 = deslocamento -1 a 1
# -----------------------------------------------------------------------------
usar_drone:
    srl  $t5,$a0,4
    andi $t6,$a0,15

    li  $t7,-1

ud_linha:
    li  $t8,-1

ud_coluna:
    add  $t9,$t5,$t7
    bltz $t9,ud_pular
    bge  $t9,8,ud_pular

    add  $t2,$t6,$t8
    bltz $t2,ud_pular
    bge  $t2,16,ud_pular

    sll  $t4,$t9,4
    add  $t4,$t4,$t2

    li  $t3,1                       # casa segura: aberta
    lb  $t2,mapa($t4)
    bgez $t2,ud_marcar
    li  $t3,2                       # mina: bandeira

ud_marcar:
    sb  $t3,estado($t4)

ud_pular:
    addi $t8,$t8,1
    ble  $t8,1,ud_coluna

    addi $t7,$t7,1
    ble  $t7,1,ud_linha

    jr  $ra
