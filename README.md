# CheckRoom

Projeto FPS em Godot 4.7. Abre `project.godot` e carrega F5.

## Atualizar

Clona este repositório uma vez. Nas atualizações seguintes, fecha o jogo e executa, dentro da pasta:

```sh
git pull --ff-only
```

O Godot importa os assets automaticamente. A pasta `.godot/` é gerada no teu computador e não faz parte do repositório.

## Gráficos

**ESC → DEFINIÇÕES → GRÁFICOS**. O perfil inicial é **Médio**.

Cinco perfis, resolução 3D, reconstrução, anti-aliasing, filtragem, materiais, sombras, reflexos, SSAO/SSIL, feixes, poeira, lente, lanterna e luminosidade. As opções ficam guardadas por computador. Durante a pausa, os gráficos são aplicados ao continuar para manter o menu fluido.

**F8** aplica Muito baixo se o jogo estiver demasiado lento. Para problemas de arranque com Direct3D/Vulkan no Windows, arrasta o executável do Godot para `Iniciar-Leve.bat`: usa OpenGL/Compatibility e Muito baixo.

## Correções visuais e otimização

- Sombras de teto/portas com filtragem estável, bias corrigido e melhor distribuição do atlas.
- Sinalética da porta com fonte MSDF dedicada e mipmaps, sem alterar a fonte da interface.
- Geometria estática agrupada por material e sala; os triângulos e as colisões originais são preservados.
- Feixes evitam amostras ocultas/fora do cone.
- Transições entre Ultra e os outros perfis conservam a reconstrução correta.
- Os perfis oficiais antigos migram automaticamente; opções personalizadas são preservadas.

Na vista de teste do lobby, os pedidos de desenho da imagem passaram de 49 para 28 no Médio (cerca de 43% menos). Este número mede trabalho de desenho; não é uma promessa de aumento de FPS. O desempenho no PC da escola precisa de ser medido nesse computador.

## Editar a geometria

As paredes/pisos/tetos e o banco mantêm os nós CSG e colisões. O desenho usa malhas agrupadas em `Graphics/Static/`. Depois de editar os CSG, regenera as malhas com o Godot fechado:

```sh
godot --headless --path . --script res://Tools/preparar_geometria.gd
```

Não se alteraram o movimento, salto, suavidade, bob, crosshair, controlos ou desenho do menu nesta revisão. Os assets e créditos anteriores continuam no projeto. Não foi integrado multiplayer.

Mais detalhes: `Graphics/LEIA-ME.txt` e `LEIA-ME-Projeto.txt`.

## Fluidez da interface

O menu usa a resolução nativa, sem o custo de renderização 3D do perfil Ultra.
A jogabilidade usa diretamente o viewport original da janela. Só ao abrir a pausa é capturada uma imagem do jogo, e a cena deixa de ser desenhada enquanto navegas. Ao continuar, a captura é libertada.
O menu tem um limite independente de 120 FPS, respeitando o VSync/monitor. O limite escolhido para o jogo volta ao continuar.
Trocar perfis ou arrastar opções gráficas na pausa guarda as preferências e aplica as alterações ao continuar.
O hover só inicia uma animação quando o estado muda, em vez de a reiniciar a cada movimento do rato.

## Inércia da lanterna

O feixe acompanha o olhar com recuperação suave (constante de 0,10 s), limitada a 14° de desvio para não ficar para trás em viragens rápidas.
O feixe fica centrado na crosshair em repouso, sem desvio lateral ou vertical. O halo acompanha a mesma direção. O rato, a câmara e o movimento mantêm a resposta anterior.
Os valores `atraso_lanterna` e `limite_atraso_lanterna` estão no Inspector do Player, no grupo Lanterna.

## Correção da regressão de renderização

Foi removido o SubViewport introduzido na revisão anterior: não há render target adicional de apresentação, cópia contínua de toda a imagem ou input encaminhado durante a jogabilidade. Os perfis conservam a qualidade e a resolução anteriores.

Foi reproduzida e corrigida a falha da lanterna em Baixo: o projetor estava ativo sem os dados de sombras de que necessita. O feixe com anéis usa agora um pequeno canal de profundidade sem casters quando as sombras reais estão desligadas. Foram verificados parede e chão nos cinco perfis.

## Objetos examináveis

Há um cartão de acesso e um registo de manutenção na mesa perto do início do lobby.
Aponta para um deles e carrega **E**. Arrasta com o botão esquerdo para rodar, usa a roda para aproximar/afastar e **R** para repor a vista. **E**, **Esc** ou **Devolver** fecham o exame e repõem o objeto exatamente no sítio original.

Ao pegar, o objeto desloca-se para a frente da câmara e pode ser rodado e aproximado no próprio cenário, que continua visível. O mundo continua a simular durante o exame; só os comandos do jogador ficam suspensos enquanto o rato roda o objeto. Não existe fundo preto, captura de ecrã ou viewport adicional.

Para adicionar objetos: usa um `StaticBody3D` com `Interaction/inspectable.gd`, uma colisão e um filho `Visual` com as malhas. Preenche `nome` e `descricao` no Inspector. O sistema reutiliza as malhas e os materiais e inclui as marcações `Label3D` do objeto.

## Inventário

A tecla **\** abre e fecha o painel do lado direito; **Esc** também fecha.
Ao examinar um objeto, **G / Guardar** recolhe-o para um dos 16 espaços. Seleciona o objeto no inventário e escolhe **Examinar** para o voltar a ver à frente do jogador. **F / Esc** regressa ao inventário. Os objetos guardados deixam de aparecer na mesa.

A grelha de 16 espaços (quatro colunas em janelas normais) abre à direita, sem fundo ou escurecimento do cenário. Clica num objeto guardado para mostrar a informação e o botão Examinar. F ou o botão inicia o exame; as setas selecionam e Esc/\ fecha. No cenário, E interage com objetos e portas; F liga a lanterna. Guardar durante o exame usa G. O mundo continua a correr e a ser desenhado com o inventário aberto; só os comandos do jogador ficam suspensos enquanto o rato controla a grelha. O inventário mantém-se durante a sessão da cena; ainda não existe gravação em disco. As barras de scroll do inventário e das definições ficam ocultas; a roda do rato continua funcional.

## HUD e stamina

Donut no canto inferior esquerdo com stamina de 0–100, estado de corrida/recuperação e indicação de agachado. À direita: estado real da lanterna e quantidade de objetos no inventário. A HUD oculta-se nos menus, inventário e inspeção; a crosshair conserva o seu desenho.

Correr consome 18 unidades/s apenas quando há deslocação real no chão. Recupera 24/s após 0,9 s sem consumo. Ao esgotar, a corrida volta a estar disponível a partir de 25%. Andar, saltar, sensibilidade e câmara mantêm os valores anteriores. Os parâmetros estão no grupo Stamina do Player.

## Diagnóstico e trabalho redundante

**F9** abre/fecha medições de FPS, tempo médio por frame, processo/física, render CPU/GPU, resolução, perfil e geometria desenhada. Ativa durante a jogabilidade para medir o jogo; na pausa mede o menu. Render CPU não representa todo o trabalho de CPU. GPU pode aparecer como n/d quando o backend não fornece a medição. A instrumentação de render fica desligada quando fechas o diagnóstico.

HUD e crosshair conservam os comandos de desenho quando o estado não muda. Num ensaio de 60 frames parados, cada um passou de 60 reconstruções para zero. Animações, números e alterações de estado continuam a atualizar. O blur da lente evita oito amostras repetidas onde o raio de blur é zero; o teste A/B com uma textura de detalhe produziu imagens idênticas. Não se reduziram perfis, resolução, efeitos ou velocidades. O ganho em FPS numa RTX deve ser medido nesse computador.
