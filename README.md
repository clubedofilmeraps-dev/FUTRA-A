# FutRaça — versão de teste

Esta versão é uma reconstrução do FutRaça sobre o motor aberto **Soccer Engine (soccer-js)**, de Thiago Campos Viana, distribuído sob licença MIT. O código original e a licença foram preservados; consulte [LICENSE](LICENSE).

## Jogar no Windows

1. Extraia o ZIP completo para uma pasta.
2. Dê dois cliques em `INICIAR-FUTRACA.bat`.
3. O navegador abrirá a tela de partida.
4. Clique em **Iniciar partida**.

É necessário ter Python 3 instalado para iniciar o servidor local. Alternativamente, abra um terminal nesta pasta e execute `python -m http.server 8765`; depois acesse `http://localhost:8765/html/index.html`.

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

## O que já vem da base

- Partida 11 contra 11 com formações configuráveis.
- IA de posicionamento, marcação, apoio, passe e finalização.
- Controle humano de um atleta, com troca automática após passe.
- Física da bola, goleiros, árbitro e regras de partida.
- Laterais, escanteios, faltas, pênaltis e impedimento.
- Placar, relógio, replay e controles de velocidade.
- Testes automatizados do motor e do controle manual.

## Desenvolvimento

Requisitos: Node.js 18+.

```bash
npm install
npm run build
npm test
python -m http.server 8765
```

Abra `http://localhost:8765/html/index.html`.

## Estado da versão

Esta é a primeira versão jogável baseada no motor externo, ainda em fase de integração e ajuste para o FutRaça. Não é uma versão final. A próxima etapa será testar visualmente as partidas e corrigir problemas observados de controle, colisão, posicionamento, câmera e equilíbrio da IA.

## Créditos e licença

Motor-base: [haeretici/soccer-js](https://github.com/haeretici/soccer-js), por Thiago Campos Viana. Licença MIT, mantida neste repositório. FutRaça é um projeto independente e não é afiliado a ligas, clubes ou federações.
