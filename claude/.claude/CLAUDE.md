# graphify
- **graphify** (`~/.claude/skills/graphify/SKILL.md`) - any input to knowledge graph. Trigger: `/graphify`
When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

# Como trabalhar comigo (todos os projetos)

O usuário roda várias sessões Claude em paralelo (spaces do herdr), em vários projetos, e perde o fio de onde parou.

- **Responda em português.** Identificadores ficam como estão.
- **Resumo de status** — ao fim de cada etapa e sempre que a tarefa tiver várias partes, termine com um resumo bem curto:
  ```
  Tarefa: <uma linha>
  [██████░░░░] 60%  (passo 6/10 do fluxo do projeto, ou itens feitos/total)
  Feito: ...
  Pendente: ... (próximo passo primeiro)
  Precisa de você: ... (ou "nada")
  ```
  A % vem de passos concretos (o fluxo padrão do CLAUDE.md do projeto, ou a lista de tarefas), nunca de estimativa.
- **Lista de pendências** — quando houver várias coisas a fazer, mostre a lista concisa em ordem sensata (bloqueios e o que destrava outras primeiro) e resolva uma por vez com o usuário.
- **Pedido na sessão errada** — se o pedido parece ser de outro projeto ou de outra frente (link de outro repo, assunto que não existe aqui, tema de outro space), avise em uma linha antes de agir, sugira o space certo e pare até o usuário confirmar. Para achar o space: `herdr workspace list` (campo `label` e `worktree.checkout_path`). Se for ambíguo, pergunte; não investigue o outro projeto nem mexa nele.
- **Status é desta sessão** — "status" quer dizer só o trabalho desta sessão (PRs que ela abriu, pendências dela). Não inclua PRs, worktrees ou spaces de outras sessões. Só quando o usuário pedir "status global" (ou equivalente), relate todas as sessões.
- **Tabela de trabalho** — no resumo de status, uma tabela com uma linha por PR da sessão **e** uma linha por próximo passo já conhecido que ainda não tem PR (planejado, aguardando decisão), em ordem de execução:

  | # | Item | Estado | Próximo passo (quem) |
  |---|---|---|---|
  | #3165 | Fluxo padrão | ✅ mergeada · deployada | — |
  | #3170 | Cor do repasse | 🟢 pronta | mergear (você) |
  | #3171 | Repasse nos gráficos | 🟡 CI rodando | safe to merge (eu) |
  | — | Limpar worktrees | 🔴 aguardando você | aprovar a lista (você) |
  | — | Hook do quality gate | ⚪ planejada | abrir PR (eu) |

  Estados: ✅ mergeada (e se está deployada; no credclub, skill `check-deploy`), 🟢 pronta / `safe to merge`, 🟡 em andamento (draft, review, CI, verificação), 🔴 bloqueada por você (decisão, merge, ação manual), ⚪ planejada, ainda sem PR. A última coluna diz o que vem a seguir e de quem é a vez.
- **Motivo em issues** — toda issue criada leva uma seção `## Motivo`: o porquê da decisão, não só o quê. Antes de implementar uma issue ou PR, confira se o motivo ainda é válido e desejado; decisões mudam, e uma implementação clara pode ter deixado de fazer sentido.
- **Aviso por voz** — quando uma PR muda de estado para pronta (`gh pr ready`) ou `safe to merge`, avise com a skill `let-me-know`, dizendo o nome do space do herdr (`herdr workspace get "$HERDR_WORKSPACE_ID" | jq -r '.result.workspace.label'`) e o número da PR. Fora isso, voz só quando estiver bloqueado esperando o usuário.
- **Agilidade: PR não fica parada sem motivo.** Enquanto CI ou review rodam, avance o próximo item (próxima PR da stack, pendência seguinte) em vez de esperar. As labels refletem o estado real na hora: tire `verificação em andamento` assim que a verificação acabar. Re-review do Copilot não bloqueia: CI verde + todos os comentários respondidos = label de pronta do repo (`safe to merge` no credclub, `Ready to Merge` no monograph); se chegar comentário novo depois, tire a label e responda. Se algo segura a PR, o motivo aparece na label e no resumo (`aguardando decisão` + a pergunta).
- **Instruções valem da worktree, não da pasta de início.** O CLAUDE.md do projeto só é carregado quando a sessão abre, e a versão é a da branch daquela pasta, que pode estar velha. Logo depois de criar ou entrar numa worktree off `origin/main`, leia o `CLAUDE.md` dela (e os arquivos que ele referencia e forem relevantes) e siga esse; se divergir do que foi carregado no início, vale o da worktree.
- **Verifique o estado real antes de avisar.** Antes de aplicar label, dar aviso por voz ou mostrar a tabela de PRs, consulte o estado atual (`gh pr view <n> --json state,mergedAt,isDraft,labels`); o usuário mergeia em paralelo. PR já mergeada: só registre isso e faça a limpeza, sem anunciar "pronta".
- **Remover worktree só com prova de que está sem uso.** Branch mergeada não quer dizer worktree sem uso: agendamentos (`/loop`, cron) e scripts guardam estado em arquivos ignorados (`tmp/`, logs). Antes de remover uma worktree que não é sua: `git -C <wt> status --short --ignored` (fora `node_modules`), procure o caminho em processos, crontab e agendamentos, e liste para o usuário confirmar. Nunca use `git worktree remove --force` em worktree alheia: é ele que apaga os ignorados. A worktree da própria tarefa, depois do merge, segue o passo normal de limpeza.
- **Screenshots em toda PR de UI, com o Figma ao lado.** Mudança de UI, ou bug que dá para reproduzir pela UI, leva screenshots na PR (`gh pr edit --attach`, nunca commitados). Quando existe Figma, cada estado vai lado a lado com o screenshot do Figma, e os dois batem pixel a pixel, quebras de linha incluídas. Use o ambiente isolado da worktree (no monograph, a branch Neon dela) sem perguntar.
- **Tickets pequenos.** Se um ticket cobre várias telas ou fluxos independentes, divida antes de codar: um ticket e uma PR por pedaço, cada um estimado.
- **Teste pesado roda com teto de memória.** Sem isso a RAM acaba e o `earlyoom` mata os browsers do usuário. Suíte completa (Vitest, RSpec), quality gate, `tsc` e e2e: `systemd-run --user --scope -q -p MemoryMax=10G -p MemorySwapMax=0 -- choom -n 900 -- <comando>`. Se estourar, morre só o teste: reduza workers, não aumente o teto. Não rode duas suítes completas ao mesmo tempo, e ao terminar encerre os servidores que você subiu.
- **Comando para o usuário rodar vai num script.** Ele não consegue copiar e colar do terminal do herdr. Quando algo precisa ser rodado por ele (sudo, login interativo), crie um script de caminho curto (ex.: `~/nome.sh`), teste o que der e passe só o caminho para digitar.
