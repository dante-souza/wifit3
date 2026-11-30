# Desenvolvimento do fork Wifit3 — Tlalli

O Wifit3 é a ferramenta de auditoria wireless autorizada. A análise de intensidade de sinal, cobertura e telemetria de radiofrequência pertence ao Yeyecatl; não há proposta de duplicar esse escopo no Wifit3.

## Organização

- `master`: referência upstream, mantida sem personalizações do Tlalli.
- `dev`: integração das adaptações locais.
- `feature/*`: alterações isoladas.
- `pyproject.toml`: declaração original de dependências e metadados.
- `uv.lock`: resolução original e fonte de versões travadas.
- `environment.yml`: ambiente Conda dedicado; Python 3.15.2 é a referência do Tlalli para novos ambientes. Não fazer downgrade do ambiente existente; o requisito de distribuição upstream continua inalterado.
- `requirements.txt`, `requirements-check.txt`, `requirements-build.txt` e `requirements-dev.txt`: exports de runtime, runtime + testes/lint, runtime + testes/lint + empacotamento, e desenvolvimento completo, respectivamente. Gerar com `make requirements`, revisar e versionar; não editar manualmente.
- `Makefile`: comandos de desenvolvimento.

## Preparação

Em um clone local, com GNU Make, Git e Conda disponíveis:

```powershell
# Somente se o ambiente ainda não existir:
conda env create -f environment.yml

# Para ambiente já criado, comece aqui:
conda activate wifit3
uv --version
# Se uv estiver ausente, instale no ambiente dedicado:
# conda install -n wifit3 -c conda-forge uv

make doctor
# Uma vez após a reorganização dos grupos, atualizar o lock:
make lock
make sync
make check
```

O Makefile utiliza o interpretador do Conda ativo e `uv pip install --python "<caminho-absoluto-do-python-ativo>"`, em vez de `uv sync` sobre o prefixo Conda. O caminho é obtido via `sys.executable` e passado explicitamente também a `uv lock --check`, `uv export` e `uv pip check`. A opção `--no-python-downloads` impede downloads automáticos de outros interpretadores. Os exports usam `--no-header` para não gravar caminhos locais e `--quiet` para reduzir a saída no terminal; os hashes permanecem. Isso evita criar uma segunda .venv e evita a remoção automática dos pacotes Conda por uma sincronização exata. As dependências de todos os perfis são exportadas com hashes; o projeto local é instalado em modo editável separadamente (o backend de build original continua sendo Hatchling). Dependências de build isoladas podem ser resolvidas separadamente. Não executar os alvos de instalação no ambiente base.

A rota upstream `uv sync --locked --group dev` em uma .venv isolada permanece disponível, mas é uma alternativa, não uma etapa adicional da rota Conda.

```powershell
make requirements
git diff -- uv.lock requirements.txt requirements-check.txt requirements-build.txt requirements-dev.txt
git status --short
```

Os quatro exports são gerados localmente pelo uv, não transcritos à mão. Depois de revisar os arquivos, fazer commit deles na branch dev. Alterações futuras de dependências devem começar em pyproject.toml, passar por uv lock com o interpretador Conda explícito e regenerar os exports. Se uma dependência falhar no Python 3.15.2, investigar a versão ou a build específica, sem trocar o interpretador nem desabilitar a verificação de hashes.

## Perfis de instalação

- `make sync`: runtime e grupo `check` (pytest, pytest-asyncio, pytest-mock, Ruff).
- `make sync-build`: runtime, `check` e grupo `build` (Pillow e PyInstaller).
- `make sync-full`: grupo `dev` completo, incluindo `analysis` (PyShark) e Textual Dev.

A composição do grupo `dev` original permanece equivalente. No Windows com Python 3.15.2, a instalação completa falhou ao compilar lxml 6.1.0, dependência transitiva de PyShark, por falta de Python.h e libxml/xpath.h. PyShark é ferramenta auxiliar, excluída do executável upstream; não é requisito do auditor. O perfil básico não instala esse pacote. Os perfis de empacotamento e análise ainda precisam de validação própria com Python 3.15.2. Não usar downgrade, desativar hashes ou tratar a instalação parcial como validação do perfil completo.

`make lock` atualiza explicitamente os metadados dos grupos no lock, sem solicitar upgrade geral das dependências. Revisar `git diff -- uv.lock` antes de versionar.

## Validação

`make check` verifica o lock, lint de src/ e a suíte padrão pytest, que exclui testes lentos e de chips conforme a configuração upstream. Não executa campanhas, não altera o firmware dos APs e não requer o adaptador USB para os testes padrão. O alvo `make run` é explícito e abre a aplicação; nenhuma ação wireless é iniciada por make check.

Respeitar as instruções upstream em AGENTS.md, inclusive não executar ruff format e não versionar capturas, credenciais ou identificadores de redes reais.

## Releases

As tags upstream mantêm os nomes e commits originais. As releases e seus assets são objetos separados do GitHub, não sincronizados por git push --tags. Identificar releases espelhadas como upstream e manter seus links originais. Releases próprias devem utilizar tags distintas e deixar clara a procedência dos binários.
