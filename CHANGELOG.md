# Changelog

## [DSpace 9.4]

Migração do projeto de DSpace 7.6.1 para DSpace 9.4.

### Alterado
- `pom.xml`: parent `org.dspace:modules` 9.4; `javax.servlet-api` substituído por `jakarta.servlet:jakarta.servlet-api`; `hamcrest-core` substituído por `hamcrest`; removida a dependência explícita do xoai (vem via `dspace-oai`); propriedade de teste `dspace.dir` sem `/` final; exclusões de `antlr4-runtime` (`solr-core`) e `javassist` (`cienciavitae.model`) para cumprir o enforcer.
- `EmbargoJustification`: passa a usar `org.dspace.content.AccessStatus`.
- `CienciaVitaeCurriculumDataProvider`: removido import do `OpenAIRERestConnector` (renomeado no DSpace 9).
- Configurações com merge a 3 vias (7.6.1 / RCAAP / 9.4): `item-submission.xml`, `submission-forms.xml`, `discovery.xml`, `bitstore.xml`, `crossref-integration.xml`, `requestitem.xml`, `access-conditions.xml`, `oai.xml`, `virtual-metadata.xml.openaire4`, `Messages.properties`, `openaire4.xsl`.
  - SHERPA passou a Open Policy Finder (`opf*`).
  - Nomes OpenAIRE em minúsculas (`openaireFunding`, `openaireFundingAgency`).
  - Relações `isPersonOfProject` e `isOrgUnitOfProject`.
  - Novos passos `coarnotify` e `duplicates` na submissão.
- `Dockerfile` e `Dockerfile.cli`: reescritos com base nos do DSpace 9 (JDK 17, build multi-stage, execução via `server-boot.jar`, sem Tomcat), a partir do clone do DSpace 9.4 e do `overlay/`. Os scripts RCAAP de `bin/` ficam apenas na imagem CLI, que também instala o cliente PostgreSQL.
- `README.md`: instruções de instalação para DSpace 9 e overlay.

### Movido
- `src/main/resources/{config,solr,bin}` -> `overlay/dspace/{config,solr,bin}`.
- `src/main/resources/Messages.properties` -> `overlay/dspace-api/src/main/resources/Messages.properties`.
- `src/main/resources/stats` -> `stats/`.

### Removido (já incluído no DSpace 9.4)
- Classes Java: `ItemImportServiceImpl`, `DCInputsReader`, `SubmissionConfigReader`, `Util`, `ResourcePolicyDAOImpl`, `CollectionServiceImpl`, `ChoiceAuthorityServiceImpl`, `METSRightsCrosswalk`, `CollectionDAO`, `CollectionDAOImpl`, `CollectionService`, `RequiredMetadata`, `SolrServiceIndexAccessStatusPlugin`, `Group`, `StringJsonValueMappingMetadataProcessorService`, `SubmissionConfigService`, `SubmissionConfigServiceImpl`.
- Overrides do módulo `server`: `AInprogressItemConverter`, `SubmissionDefinitionConverter`, `SubmissionDefinitionRestRepository`, `WorkspaceItemRestRepository`, `SwordAuthenticator`, `SwordUrlManager`.
- Configurações: `external-services.xml`, `solr/search/conf/schema.xml`, `oai_openaire.xsl`.
- Importação do certificado do Sherpa no `Dockerfile` e o ficheiro `sherpa.pem` (workaround de cadeia de certificação do Java antigo).
