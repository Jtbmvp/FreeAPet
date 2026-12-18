# FreeAPet — BACKUP_MANIFEST (baseline)

- **Criado em:** 2026-12-01, 15:21–15:35 (hora local)
- **Local:** `C:\Users\duart\FreeAPet-Backups\baseline-20261201-1521\` (fora das pastas de projeto)
- **Rollback:** `C:\Users\duart\FreeAPet-Backups\ROLLBACK.md` e `restore-baseline.ps1`
- **Hashes:** `SHA256SUMS.txt` nesta pasta (todos os ficheiros, exceto o próprio)

## 1. Conteúdo

| Pasta | O que tem |
|---|---|
| `folders\<pasta>\` | Cópia integral (robocopy /E, sem exclusões) de cada `C:\Users\duart\Projects\FreeAPet*`: `.git`, build/, assets/, design/, docs/, src/, tools/, workspace/, configs (`default.project.json`, `rokit.toml`, `selene.toml`, `stylua.toml`, `.gitignore`), ficheiros não rastreados e ignorados (incluindo `LIH.FOLK.VAULT.V2.FULL`, 1,36 GB, e o ficheiro local da chave Open Cloud) |
| `git\<pasta>\` | `<pasta>.bundle` (`git bundle --all`), `uncommitted.patch`, `staged.patch`, `untracked.txt`, `ignored.txt`, `status.txt`, `refs.txt`, `stash-list.txt` |
| `studio\` | Exportação do place aberto no Studio, com as alterações por gravar: 10 `.rbxm`, `instance-tree.txt`, `script-sources.luau.txt`, `service-properties.json` e `extract-studio-log.ps1` (o extrator usado) |

Não se excluiu nada. Também não havia caches a excluir.

### Pastas de projeto (verificação: ficheiros e bytes iguais na origem e na cópia)

| Pasta | Ramo | HEAD | Ficheiros | Bytes | Alterações não commitadas |
|---|---|---|---|---|---|
| FreeAPet | dc/astra-opencloud-upload | 32d51b41c258b2083d351ed412a48af915e9e1a7 | 11 761 | 2 865 606 706 | 13 não rastreados, sem diff |
| FreeAPet-Forge | dc/forge-npc-dialog | 60bb8b3acf5944f227bf99f4aaf108138e51a3af | 297 | 12 819 569 | nenhuma |
| FreeAPet-Gaia | dc/gaia-pvp-arena | 1720f9e13aaf9c9bb8c5ece5546ca4ce91eb232a | 294 | 12 819 323 | 1 não rastreado |
| FreeAPet-inbox | dc/astra-inbox-midas | 2aab01f4057f524a1a7a75b3d725e00353e9bded | 292 | 12 793 566 | nenhuma |
| FreeAPet-mm | dc/astra-matchmaking (PR #8) | 56fd6b301e0ab57dd1d641afafcb3eebcc8d97c1 | 356 | 22 947 577 | 1 não rastreado |
| FreeAPet-Nova | feat/nova | ac190e5acaf3acce0665fb1510a3fc3824f895c5 | 280 | 8 303 733 | nenhuma |
| FreeAPet-readme | dc/astra-readme-estrutura | 2172e9799eb193b0718ef0dedb2de9b58cf7e306 | 291 | 12 790 144 | nenhuma |

### Checkpoints Git (só locais)

Em cada um dos 7 clones: tag anotada `baseline-20261201-1521` e ramo `backup/baseline-20261201-1521`, ambos no HEAD da tabela. Os bundles também os incluem.
**Não foram enviados (push)**. O único remoto é o repositório partilhado `github.com/Jtbmvp/FreeAPet` (equipa do JB, coordenada pelo Atlas) e não existe um fork do dono. Para os enviar, é preciso o OK do dono/Atlas: `git push origin baseline-20261201-1521 backup/baseline-20261201-1521`.

### Place do Studio

- Place 109653985388163 "Free a Pet!", universe 10773116993, grupo 11782476. A última versão na cloud era a **397**. O Studio estava em Edit, com alterações que podiam não estar gravadas.
- **Não se gravou nem publicou nada na cloud.** O `save_place` da MCP grava na cloud nos places da cloud, por isso não foi usado.
- Método: via `execute_luau`, `SerializationService:SerializeInstancesAsync` aos filhos de cada serviço → base64 → impresso no Output → reconstruído a partir do log do Studio (`%LOCALAPPDATA%\Roblox\logs\*_Studio_*_last.log`) com `extract-studio-log.ps1`. Cada ficheiro foi verificado pelo tamanho, por um checksum Adler-32 calculado no Studio e comparado com o local, e pelo cabeçalho `<roblox!`.

| Ficheiro | Bytes |
|---|---|
| Workspace.rbxm (sem Terrain nem Camera) | 2 029 578 |
| ReplicatedStorage.rbxm | 4 218 185 |
| ServerStorage.rbxm | 4 437 367 |
| ServerScriptService.rbxm | 173 975 |
| StarterPlayer.rbxm | 451 385 |
| StarterGui.rbxm | 20 063 |
| Lighting.rbxm | 4 168 |
| TextChatService.rbxm | 8 590 |
| MaterialService.rbxm | 1 554 |
| TerrainRegion.rbxm (Terrain vazio, 0 células) | 674 |
| instance-tree.txt (203 720 instâncias, caminho + classe) | 16 766 239 |
| script-sources.luau.txt (384 scripts, código integral) | 6 644 870 |
| service-properties.json | 990 |

SoundService, ReplicatedFirst, StarterPack e Teams estavam vazios.

## 2. Dependências externas (não estão no backup local)

- Assets na cloud referenciados por ID (meshes, texturas, sons, animações, imagens): pelo menos 113 IDs `rbxassetid://` distintos só no código dos scripts, e mais nas propriedades das instâncias. Pertencem sobretudo ao grupo 11782476 (pets OriginalPets) e ao grupo jot4b Productions (uploads Open Cloud, registados em `folders\FreeAPet\build\opencloud-uploads.json`). Os `.rbxm` guardam os IDs, não os binários.
- Packages: nenhum `PackageLink` encontrado na árvore.
- A place na cloud (versão 397) e o histórico de versões do Roblox.
- Repositório GitHub `Jtbmvp/FreeAPet`: os bundles têm todos os refs locais, mas não os ramos remotos que nunca foram obtidos (fetch).
- Dados de jogadores (DataStores): não incluídos, de propósito.

## 3. Resultados da verificação (2026-12-01)

| Verificação | Resultado |
|---|---|
| Contagem de ficheiros e bytes, origem vs cópia (7 pastas) | PASS (igual em todas) |
| robocopy: falhas | 0 |
| `git bundle verify` (7) | PASS (exit 0) |
| Ensaio de restauro: clone de cada bundle para uma pasta temporária + checkout do HEAD + tag presente | PASS (7/7, HEAD igual) |
| Exportação do Studio: tamanho + Adler-32 + cabeçalho (13 ficheiros) | PASS |
| `restore-baseline.ps1` em modo de ensaio | PASS (nada alterado) |
| SHA256SUMS.txt (13 643 ficheiros) gerado; 13 571 ficheiros de `folders\` re-hasheados na origem | PASS (0 diferenças) |

## 4. Limitações

1. **Não há um `.rbxl` único.** A MCP não grava para ficheiro local sem gravar na cloud, e não tenho acesso à interface do Studio (File → Save to File As). A montagem com Lune foi bloqueada pela permissão de executar binários descarregados. O place fica preservado como `.rbxm` por serviço (filhos diretos), que se repõem com Insert from File. Recomendação: o dono faz, uma vez, **File → Save to File As… → `studio\FreeAPet-baseline.rbxl`** nesta pasta (é só uma cópia local; não publica).
2. As propriedades dos próprios serviços (Lighting, Workspace, etc.) não vão nos `.rbxm`. As principais estão em `service-properties.json` e repõem-se à mão.
3. Ficaram de fora as instâncias com `Archivable=false` e serviços pouco usados (Chat, LocalizationService, VoiceChatService, configurações do jogo e monetização), que vivem na cloud ou nas Game Settings.
4. Os checkpoints Git são só locais (ver acima).
5. A pasta `folders\FreeAPet` tem o ficheiro local da chave Open Cloud (`API Key OpenCloudRoblox.txt`). Não partilhar este backup.

## 5. Restauro (passos exatos)

1. Ler `C:\Users\duart\FreeAPet-Backups\ROLLBACK.md`.
2. Ficheiros: `pwsh -File C:\Users\duart\FreeAPet-Backups\restore-baseline.ps1 -Yes`. Antes de repor, guarda a versão atual em `pre-rollback-<timestamp>`.
3. Studio: Insert from File de cada `studio\<Serviço>.rbxm` no serviço respetivo, depois de arquivar ou apagar os filhos atuais, e repor as propriedades a partir de `service-properties.json`.
4. Publicar só com o OK do dono.

## 6. SHA256

`SHA256SUMS.txt` (formato `<hash>  <caminho relativo>`): 13 643 ficheiros. Comparação com a origem: 0 diferenças. O manifesto foi gerado antes de este ficheiro ser finalizado, por isso `BACKUP_MANIFEST.md` pode não bater com o hash listado.

