# Revisão técnica — FutRaça

## Diagnóstico da base atual

O protótipo anterior concentrava quase todo o motor de jogo em `scripts/main.gd` (mais de 1.900 linhas), com uma única cena de partida definida como entrada do projeto. Isso tornava o ciclo de produto incompleto e aumentava o risco de regressões: menu, partida, pausa, reinício e fim de jogo não tinham fronteiras de cena claras.

Este lote corrige primeiro o ciclo de entrada e saída: `scenes/menu.tscn` é agora a cena inicial; `scenes/main.tscn` continua isolada para testes do motor; o menu oferece início de partida, comandos e saída; `Esc` pausa durante o jogo e retorna ao menu quando a partida está pausada ou encerrada.

## Projetos externos analisados

- `cfpperche/2d-soccer-ai` (MIT): simulador 11 contra 11 em HTML Canvas, sem controle humano. É útil como referência de decisões de jogo, inércia, seleção de companheiros e avaliação geométrica de corredores de passe, mas não é uma base de código adequada para substituir diretamente o projeto Godot controlável.
- `nicolasbize/soccer-course` (MIT): curso/projeto de futebol 2D em Godot, útil como referência de organização e conceitos de desenvolvimento, mas não é um jogo completo pronto para receber o modo de carreira e as regras pretendidas.
- `crystal-cpp/CFM-1` (MIT): simulação 2D mais ampla, mas usa Godot 4.7 e extensão nativa C++23. A dependência de compilação nativa e o foco em gestão tornam a migração direta inadequada para o alvo Godot 4.5.1 e PCs modestos.

## Refinamento aplicado

- A seleção de passes humanos e da IA agora considera se há defensor dentro do segmento entre passador e recebedor; o alvo livre recebe prioridade e o bloqueado perde pontuação.
- A escolha de passes da IA azul/vermelha incorpora avaliação de corredor, mantendo a avaliação de distância, progressão e posição.
- A interface de menu é feita com controles nativos leves do Godot, sem imagens pesadas ou dependências externas.
- O retorno ao menu é parte do fluxo normal de pausa/fim de jogo.

## Limites de validação

- O CI headless consegue importar recursos, carregar cenas, verificar estrutura, executar testes de lógica e simular o relógio de partida.
- O CI não substitui uma sessão gráfica com teclado/controle nem valida renderização em Intel HD 4000. Não há como afirmar que o jogo está livre de bugs visuais ou que roda perfeitamente no PC do usuário sem esse teste real.
- O executável só deve ser considerado candidato a teste quando a validação e a exportação Windows da mesma revisão terminarem com sucesso.
- A partida ainda é um protótipo acelerado (3 minutos reais para representar 90 minutos de jogo); isso não equivale à duração real de 90 minutos.

## Próximas prioridades de engenharia

1. Separar o motor de partida em sistemas menores: estado da partida, árbitro/regras, física da bola, IA de equipe, controle do jogador e apresentação.
2. Trocar decisões de IA baseadas em temporizadores globais por decisões por atleta com cooldowns e estados explícitos.
3. Construir testes de regressão para recepção, posse, passes, chutes, goleiros, reposições, faltas, impedimento, cartões e transições de tela.
4. Rodar partidas determinísticas repetidas e medir métricas (passes completos, perdas, finalizações, gols, colisões inválidas e jogadores presos).
5. Só depois de estabilizar o motor, ampliar animações, opções de partida e conteúdo.