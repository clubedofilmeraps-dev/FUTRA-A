# FutRaça

Jogo de futebol 2D com câmera superior, feito em Godot 4, com foco em partidas 11 contra 11 e compatibilidade com PCs modestos.

## Estado atual

O executável agora abre em uma tela inicial própria, com acesso à partida, consulta de comandos e saída do jogo. Ao pausar ou concluir a partida, `Esc` permite voltar ao menu; `R` reinicia a partida. A partida continua acessível como cena independente em `scenes/main.tscn`, o que permite validar o motor sem passar pela interface.

A lógica de seleção de passes também foi refinada para avaliar o corredor entre quem passa e quem recebe, dando preferência a companheiros com linha de passe desobstruída. Essa abordagem foi inspirada em padrões de avaliação de corredores de passe usados em simuladores 2D abertos, sem incorporar o projeto externo como dependência.

## Estado do protótipo

O projeto já contém uma partida de teste com 22 atletas, movimentação controlada por teclado/gamepad, bola com física e altura, posse, passes variados, condução com toques independentes (a bola percorre o campo entre contatos e a posse se perde quando escapa do alcance), finalizações com diferenças de potência/curva, desarmes, carrinhos, disputas físicas com atributos, faltas, tiros livres e pênaltis (incluindo defesa do goleiro), goleiros, placar, cronômetro, pausa, reinício e estatísticas ao vivo (posse, finalizações, passes, desarmes, faltas e defesas). A bola agora gera laterais, escanteios e tiros de meta quando cruza as linhas, respeitando a equipe que tocou por último; tiros de meta são cobrados pelo goleiro, evitando reposições com um atacante teleportado à frente da baliza adversária. O impedimento é verificado no instante do passe para os dois sentidos de ataque, com tiro livre indireto para o adversário. A partida de protótipo dura 3 minutos reais, com relógio de futebol acelerado até 90:00. O cronômetro fica parado antes da saída, durante gols e nas reposições, e volta a correr quando a bola é colocada em jogo. Aos 45:00, as equipes trocam de lado e o segundo tempo começa com a saída da equipe que não iniciou. Após gols, a equipe que sofreu reinicia no centro; os atletas mantêm atributos e fôlego. O campo foi ampliado e a velocidade de atletas e bola foi elevada para dar mais ritmo à partida. O jogo usa janela inicial de 960×540 e limite de 30 FPS para reduzir a carga em PCs modestos. A simulação da partida agora avança em passos fixos de 60 Hz, desacoplados da renderização (limitada a 30 FPS), com acumulador e limite de recuperação para evitar saltos após quedas momentâneas de desempenho. Eventos de pressionamento são consumidos uma única vez por passo de simulação, mesmo quando um frame renderizado executa múltiplos passos. O console registra o renderizador e o adaptador gráfico detectados.

Os atributos individuais seguem a estrutura detalhada do EA SPORTS FC como referência. Os valores atuais são perfis provisórios por posição com pequenas variações determinísticas por atleta; ainda não representam jogadores reais. Para goleiros, o atributo `penalties` representa a capacidade de defender cobranças (não de batê-las); internamente, `gk_penalty_saving` mantém essa mesma capacidade para uso na lógica de defesas.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Movimentar | WASD ou setas | Analógico esquerdo |
| Correr | Shift | RT |
| Passe curto | J | A |
| Passe alto/cruzamento | K | X |
| Passe em profundidade | L | Y |
| Chute | I | B |
| Chapa/fatiada | E + I | RB + B |
| Cavadinha | Q + I | LB + B |
| Trivela | Ctrl + I | LT + B |
| Cobrar pênalti (azul) | W/S para mirar, I para bater | Analógico esquerdo para mirar, B para bater |
| Chute potente | Q + E + I | LB + RB + B |
| Conter/pressão | J | A (segurar) |
| Desarme em pé | I | B |
| Carrinho | K | X |
| Jockey / contenção lateral | Ctrl | LT |
| Pressão do segundo defensor | E + J | RB + A |
| Saída do goleiro (perto da área) | L (segurar) | Y (segurar) |
| Trocar jogador (defesa) | Tab ou LB | LB (botão superior esquerdo) |
| Pausar/retomar | P | Start |
| Reiniciar partida | R | — |

Os comandos de passe/chute e defesa mudam conforme a equipe está com ou sem a bola. LB troca manualmente o jogador quando sua equipe está defendendo; TAB também funciona no teclado. Quando um companheiro azul domina a bola, o controle passa automaticamente para ele. Quando o adversário domina, o controle passa automaticamente para o defensor azul de linha mais próximo. O goleiro azul só fica controlável enquanto segura a bola (inclusive em tiro de meta): analógico esquerdo para movimentar dentro da área, A para lançar a um companheiro, B ou X para chutar longo e RB + X para a reposição forte. A posse com as mãos respeita o limite de oito segundos; ao distribuir a bola, o controle volta automaticamente ao jogador de linha. Sem a bola, o goleiro permanece sob IA; a saída manual é acionada com Y apenas quando a jogada está próxima da área. A IA dos goleiros lê a trajetória provável dos chutes, ajusta a posição para cobrir o ângulo e limita a saída da baliza. Os companheiros abrem linhas de passe, dão opções de apoio e compactam o bloco sem a bola.

## Baixar para Windows

Cada compilação bem-sucedida do GitHub Actions publica um artefato chamado `FutRaca-Windows`. Abra a aba **Actions**, selecione a execução mais recente de **FutRaca - Build Windows** e baixe o artefato em **Artifacts**. O ZIP contém o executável e os arquivos exportados necessários.

## Rodar pelo Godot

1. Instale Godot 4.5.1 Standard.
2. Clone ou baixe este repositório.
3. Importe a pasta do projeto no Godot.
4. Execute `scenes/main.tscn` ou pressione F6.

## Limitações conhecidas do protótipo

- Ainda faltam substituições, disputa de pênaltis em série (após empate) e reposições com animações/posicionamento formal. Faltas dentro da área geram pênalti; fora geram tiro livre. Cartões amarelos, segundo amarelo e vermelho já são registrados; expulsos deixam de se movimentar e participar das disputas. O impedimento e as reposições já têm lógica básica de decisão, mas ainda precisam de refinamento visual e testes de situações-limite. Laterais, escanteios e tiros de meta já têm atribuição básica de posse, mas ainda não incluem a rotina completa de bola parada.
- As animações e os visuais ainda são formas 2D simples.
- A IA tática ainda é básica; o foco atual é validar o ciclo de jogo e os controles. O sistema de contato e domínio ainda requer calibração em partidas reais, principalmente em disputas com vários atletas próximos. A IA já varia chutes (bico, chapa/fatiada, trivela, cavadinha e peito do pé) e passes (curto, profundidade, rasteiro forte, lançamento e efeito) conforme pressão, distância e atributos. A formação-base é mantida em memória durante a partida, e o fôlego da IA acompanha o deslocamento em vez de se regenerar continuamente.
- Não há elenco licenciado nem banco de dados real de jogadores.
- A compatibilidade e o desempenho precisam ser testados em máquinas reais, especialmente no hardware-alvo de baixo desempenho. A validação automática compila os scripts, carrega a cena, verifica os 22 atletas, passes, finalizações com efeito, placar e reinício, e exige o teste básico antes da exportação Windows. Isso não substitui teste em GPU física. Se o jogo falhar ao abrir, não insista em executar repetidamente; registre se o Windows continua ligado e, se possível, envie o erro do console.

## Próximo marco

Concluir a validação prática da partida 11x11, ampliar regras de jogo e controles, depois aprofundar IA/táticas e iniciar carreira de jogador.