# FutRaça

Jogo de futebol 2D com câmera superior, feito em Godot 4.5.1. O objetivo é oferecer partidas profissionais 11 contra 11, com controle direto de um atleta e IA para os demais, mantendo compatibilidade com PCs modestos.

## Versão 0.2.0-beta

Esta versão usa o motor completo de partida como experiência principal. O menu inicial abre a simulação completa em scenes/main.tscn; a cena experimental isolada em scenes/prototype_match.tscn fica preservada apenas para testes de conceito e não é usada no executável.

### Conteúdo incluído

- 22 atletas em campo, incluindo dois goleiros.
- Controle direto do jogador azul, troca automática para o receptor e troca manual na defesa.
- IA de posicionamento, apoio, pressão, perseguição à bola, passes e finalizações.
- Condução com toques independentes, bola com velocidade, atrito, curva e altura.
- Goleiros com posicionamento, leitura de trajetória, defesa, encaixe e reposição.
- Primeiro e segundo tempo, troca de lados, placar, cronômetro, pausa e reinício.
- Laterais, escanteios, tiros de meta, impedimento, faltas, tiros livres e pênaltis.
- Cartões amarelos, segundo amarelo e expulsões.
- Estatísticas de posse, finalizações, passes, desarmes, defesas e disciplina.
- Menu inicial, tela de controles e retorno ao menu após pausar ou terminar.
- Renderização 2D leve, sem dependência de modelos 3D ou pacotes externos.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Movimentar | WASD / setas | Analógico esquerdo |
| Correr | Shift | RT |
| Passe curto / conter | J | A |
| Passe alto / carrinho | K | X |
| Passe em profundidade / saída do goleiro | L | Y |
| Chute / desarme em pé | I | B |
| Chapa | E + I | RB + B |
| Cavadinha | Q + I | LB + B |
| Trivela | Ctrl + I | LT + B |
| Trocar jogador na defesa | Tab | LB |
| Pausar / retomar | P | Start |
| Reiniciar | R | — |
| Pausar e depois voltar ao menu | Esc | Back |

Os comandos mudam de acordo com a posse. Durante uma cobrança de pênalti azul, W/S ou o analógico ajustam a mira e I/B executa a cobrança.

## Baixar para Windows

Cada compilação bem-sucedida do GitHub Actions publica um artefato chamado FutRaca-Windows. Abra Actions, selecione a execução mais recente de FutRaça - Build Windows e baixe o ZIP em Artifacts. O ZIP contém o executável e os arquivos necessários.

## Rodar pelo Godot

1. Instale Godot 4.5.1 Standard.
2. Clone ou baixe este repositório.
3. Importe a pasta do projeto no Godot.
4. Execute scenes/menu.tscn.

## Limitações conhecidas

- A lógica de IA e o contato entre atletas ainda precisam de calibração com partidas observadas por uma pessoa.
- As formas vetoriais substituem sprites e animações de captura; o visual é funcional, mas ainda não é uma apresentação comercial.
- Não há elenco licenciado, banco de dados real de jogadores, substituições ou modos carreira/torneio.
- A validação automatizada cobre regras e estados principais, mas não substitui teste visual em uma máquina Windows real e com controle físico.
- A duração da partida é acelerada para caber em poucos minutos de jogo real.

## Próxima etapa

Calibrar a IA e o domínio da bola a partir de partidas observadas; depois, expandir elenco, substituições e modos de jogo.
