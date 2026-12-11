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

## Auditoria de simulação — dezembro de 2026

### Referências externas adicionais

- **Open Clutch XI** (EPL-2.0): referência mais completa encontrada para arquitetura de partida jogável. O projeto separa simulação determinística e apresentação, usa snapshots de quadro, comandos independentes do dispositivo, fases explícitas de partida, IA baseada em utilidade e bola que não fica permanentemente colada ao atleta. É um jogo 3D TypeScript/Three.js para navegador; não é uma substituição direta para o FutRaça em Godot 2D. A licença EPL-2.0 também precisa ser respeitada caso algum código seja reutilizado. Nesta auditoria, foram estudados os padrões arquiteturais; nenhum código-fonte foi copiado.
- **2D Soccer AI** (MIT): continua útil como referência leve de futebol 11x11 visto de cima, especialmente atribuição de perseguidor, manutenção de formação, inércia e escolha de passes com corredor livre.
- **Godot 4.5 — Physics Introduction / Idle and Physics Processing**: orienta manter atualizações relacionadas à simulação em frequência fixa, separadas da taxa variável de renderização.

### Correções aplicadas

- A partida deixou de avançar toda dentro do callback de renderização sem controle de frequência. O motor agora usa acumulador com passo fixo de 1/60 s; o renderizador pode continuar limitado a 30 FPS para preservar desempenho em computadores modestos.
- O acumulador é limpo ao reiniciar a partida e quando o jogo está pausado ou encerrado.
- Entradas de pressionamento (passe, chute e comandos equivalentes) são consumidas apenas uma vez, mesmo se um frame precisar executar vários passos de simulação.
- Corrigido o contador de passes do time azul: o passe humano era executado e a bola era liberada, mas a estatística não era incrementada.
- A validação agora inclui uma simulação de dez segundos de jogo 11x11, verificando valores finitos e limites do campo para bola e atletas ativos, além dos testes existentes de pausa, retomada, passe e regras.

### Limites atuais

O teste de dez segundos é uma verificação de estabilidade do loop, não prova de realismo tático, qualidade visual ou compatibilidade com GPU física. O CI headless também não consegue confirmar a sensação de controle no PC-alvo. Próximas auditorias devem medir partidas completas com sementes fixas, registrar eventos e estatísticas, e investigar recepção, drible, pressão, marcação e comportamento dos goleiros antes de ampliar conteúdo.


## Condução de bola e reprodutibilidade

- A posse de linha não reposiciona mais a bola rigidamente na frente do atleta em todos os frames. Cada jogador tem um temporizador individual de toque; entre contatos, a bola percorre sua trajetória sob atrito e pode sair do alcance, tornando-se uma bola livre.
- A posse é perdida quando a distância entre atleta e bola supera o limite de controle. O vetor de velocidade é preservado na transição, permitindo disputa e recuperação em vez de congelar a bola.
- A IA e as ações aleatórias da partida usam um `RandomNumberGenerator` próprio do motor. Os testes podem fixar a semente e comparar o estado final de partidas repetidas.
- O smoke test cobre toque de condução, deslocamento livre da bola, perda de posse e repetição determinística com a mesma semente. Esses testes verificam a lógica, mas a calibração de distância/ritmo ainda precisa de playtesting visual.
