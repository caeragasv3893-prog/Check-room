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

Cinco perfis, resolução 3D, reconstrução, anti-aliasing, filtragem, materiais, sombras, reflexos, SSAO/SSIL, feixes, poeira, lente, lanterna e luminosidade. As alterações são imediatas e ficam guardadas por computador.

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
