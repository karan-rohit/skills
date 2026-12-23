# Appendix B: Contract and symbol verification

- **New or changed field** (struct, proto message, DTO, DB column). Present as a mini-table: defined (`path:line`); set by every constructor, literal, and builder (grep `TypeName{`); converted in every mapper (proto, domain, DB, API); validated and defaulted; persisted (schema, migration, serialization tags); read by its consumers; asserted by tests; documented in the API spec.
- **New enum value or constant:** handled in every `switch`, `match`, or lookup map over that type, and its string form matches the external contract.
- **String-keyed references:** config keys, env vars, JSON or YAML tags, SQL columns, feature flags, label selectors, unstructured Kubernetes fields, template and Ansible variables, metric names. Grep both producer and consumer and cite both, because compilers don't check these.
- **Changed signature or interface:** every caller, implementation, and mock is updated; search other repos for exported or cross-service symbols.
- **Generated artifacts:** if `.proto`, OpenAPI, or mock sources changed, the regenerated files are in the diff and consistent with them.
- **Compiled vs. dynamic languages:** a passing build proves existence in Go, Java, or TypeScript, but not meaning (units, formats, nullability, zero values). Python has no compiler safety net: verify every attribute, method, keyword argument, dict key, and import on changed lines against its definition.
