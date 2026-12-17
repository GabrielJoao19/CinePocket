# CinePocket

Aplicação Flutter para a atividade de comunicação segura com uma API REST JWT.
Inclui API própria FastAPI/SQLite para contas reais do projeto e favoritos
persistentes separados por usuário. O catálogo vem da Studio Ghibli API.

O Flutter chama somente a API própria: cadastro, login, identidade, filmes,
busca e favoritos. Após login, grava o JWT em `flutter_secure_storage`, recupera
o token para cada requisição protegida e consulta os filmes automaticamente.
HTTP 401 apaga sessão e dados em memória e retorna ao login. Logout também
limpa a coleção local; novo login recupera do servidor apenas os favoritos da conta.

## Executar

Veja [as instruções do servidor HTTPS](backend/README.md), incluindo configuração
de certificado confiável para desenvolvimento local.

```sh
flutter pub get
flutter run --dart-define=API_BASE_URL=https://seu-servidor
```

Não existem credenciais públicas pré-configuradas. Use **Criar conta** e cadastre
duas contas para demonstrar o isolamento dos favoritos. A chave de assinatura
JWT existe somente no servidor; não a inclua no aplicativo ou repositório.

## Verificar

```sh
flutter analyze
flutter test
flutter build web
```

Os testes do servidor estão em `backend/tests`; os testes Flutter cobrem Bearer,
cofre, falhas de comunicação, JSON, navegação, busca e troca de contas.

- [Justificativa, implementação comentada e evidências](docs/justificativas/implementacao-comunicacao-segura.md)
- [Contrato da API e teste com duas contas](backend/README.md)

Capturas Web demonstram o fluxo, mas não substituem teste do cofre em Android/iOS.

## Lista para assistir com SQLite

A lista salva filmes incluídos manualmente no dispositivo, com título, ano,
status de assistido e anotações. Ela atende ao caso em que a pessoa quer
consultar e editar sua lista mesmo quando a API está indisponível. Os registros
são compartilhados por quem usa a mesma instalação do app. Na Web, a lista é
local ao perfil do navegador e à origem (endereço e porta).

Abra **Lista para assistir** na tela de login ou toque no marcador na barra
do catálogo. Use **Novo filme** para inserir, o lápis para editar e a lixeira
para excluir. Digite parte de um título em **Buscar por título** e pressione
Enter ou toque na lupa. A busca usa `LIKE` com argumento SQL.

No primeiro acesso, a classe `WatchlistDatabase` abre
`cinepocket_watchlist.db` e cria a tabela `watchlist_entries` pela opção
`onCreate` do `sqflite`. `WatchlistEntry.toMap()` prepara os valores gravados
e `WatchlistEntry.fromMap()` reconstrói cada registro consultado.

A lista funciona em Android, iOS, macOS e na Web. Para rodar na Web fora do
Docker, prepare o WebAssembly e o worker antes de iniciar o app:

```sh
flutter pub get
dart run sqflite_common_ffi_web:setup
flutter run -d chrome --web-port=8080
```

Para verificar a persistência no celular, cadastre dois filmes, encerre o app
e abra novamente a lista. Na Web, feche e reabra na mesma origem e no mesmo
perfil do navegador. Depois busque um filme, altere o status e exclua o registro
pela interface.

[Apresentação da atividade em HTML](docs/cinepocket-persistencia.html).
