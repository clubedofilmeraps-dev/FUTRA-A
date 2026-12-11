# FutRaça — versão de teste

Esta versão usa o motor Soccer Engine em JavaScript. O código-base e a licença MIT foram preservados; consulte [LICENSE](LICENSE).

## Jogar no Windows

1. Baixe o arquivo FutRaca-1.0.0-Windows.exe na seção Artifacts da execução mais recente do workflow FutRaca Windows build.
2. Dê dois cliques no executável. O jogo abre em uma janela própria.
3. Não precisa instalar Python, Node.js ou abrir terminal.

O executável contém o runtime necessário e inicia o servidor local interno do jogo automaticamente.

## Controles

O controle manual do Time A já vem ativado.

| Ação | Tecla |
|---|---|
| Movimentar | WASD ou setas |
| Passe curto | Num 1 (ou tecla 1) |
| Lançamento | Num 2 (ou tecla 2) |
| Chute | Num 3 (ou tecla 3) |
| Trocar jogador | Num 4 (ou tecla 4) |
| Correr | Shift |
| Pausar | Botão Pausar |

As ações de passe e chute usam carregamento: segure a tecla e solte para executar com mais força. Os demais 21 atletas são controlados pela IA.

## Desenvolvimento

O motor e a lógica continuam em JavaScript. Electron é usado somente para empacotar o jogo como aplicativo Windows.

Requisitos para desenvolvimento: Node.js 20+.

```bash
npm install
npm run build
npm test
npm run dist:win
```

## Créditos e licença

Motor-base: [haeretici/soccer-js](https://github.com/haeretici/soccer-js), por Thiago Campos Viana. Licença MIT, mantida neste repositório. FutRaça é um projeto independente e não é afiliado a ligas, clubes ou federações.
