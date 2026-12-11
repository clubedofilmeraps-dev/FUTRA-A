# FutRaça — reconstrução da base de jogo

Esta branch introduz uma base isolada de partida top-down 11 contra 11. A versão anterior permanece preservada na branch `main`.

## Protótipo atual

- Campo 2D desenhado proceduralmente, sem dependências de assets.
- 22 jogadores em formação inicial 4-3-3.
- Controle de um atleta do time azul; IA controla os outros 21.
- Movimento com aceleração/inércia, aproximação defensiva, apoio e ocupação de espaço.
- Bola independente, condução, passe, lançamento e chute.
- Placar, relógio acelerado, gol, reinício, pausa e troca de jogador.

## Controles

- WASD / setas: movimentar
- Shift: correr
- J: passe
- I: chute
- K: lançamento
- Tab: trocar para o jogador azul mais próximo da bola
- P / Esc: pausar
- R: reiniciar
- Enter: nova partida após o fim

## Referência de gameplay

A lógica de jogo toma como referência conceitual o projeto MIT [2D Soccer AI vs AI](https://github.com/cfpperche/2d-soccer-ai), especialmente sua formação 4-3-3, perseguição pelo atleta mais próximo, apoio por posse e movimento com inércia. O código do protótipo foi escrito em GDScript; não é uma cópia do HTML/JavaScript original. Consulte o repositório original para o aviso MIT.

## Estado

Isto é uma fundação jogável, não uma versão final: ainda faltam goleiros especializados, colisões completas entre atletas, faltas, laterais, escanteios, impedimento, animações, áudio e testes de jogabilidade visual.
