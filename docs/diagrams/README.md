# Diagramas de Arquitectura y Flujos de Usuario — Food Friend

Índice de diagramas generados con **Mermaid** a partir de la implementación actual en `lib/` y `api/`, junto con sus versiones renderizadas en PNG (`docs/diagrams/images/`).

| Diagrama | Archivo Fuente y Vista | Imagen Renderizada | Propósito |
| :--- | :--- | :--- | :--- |
| **Arquitectura General** | [arquitectura-sistema.md](arquitectura-sistema.md) | [arquitectura-sistema.png](images/arquitectura-sistema.png) | Resumen visual para `README.md` con cliente *Offline-First*, *Vercel Proxy*, *Blob* y *VTEX IO*. |
| **C4 Context** | [c4-context.md](c4-context.md) | [c4-context.png](images/c4-context.png) | Límites del sistema, actor principal y sistemas externos (*Gemini*, *TheMealDB*, *VTEX IO*, *Vercel Blob*). |
| **C4 Container** | [c4-container.md](c4-container.md) | [c4-container.png](images/c4-container.png) | Contenedores internos, persistencia local `SharedPreferences`, *endpoints* `/api/*` y *cron* diario. |
| **Grafo de Dependencias** | [dependency-graph.md](dependency-graph.md) | [dependency-graph.png](images/dependency-graph.png) | Dependencias reales entre las 9 áreas funcionales de `lib/features/`, `lib/core/` y capas de datos. |
| **Flujo de Usuario: Onboarding** | [user-flow-onboarding.md](user-flow-onboarding.md) | [user-flow-onboarding.png](images/user-flow-onboarding.png) | Recorrido de primeros 2 minutos: selección de modo (`Simple`/`Completa`/`Personalizada`) y guía en 2 pasos. |
| **Flujo de Usuario: Ciclo Diario** | [user-flow-cooking-loop.md](user-flow-cooking-loop.md) | [user-flow-cooking-loop.png](images/user-flow-cooking-loop.png) | Ciclo completo de despensa, recetas, planificador, ahorro `GTQ`, `"Lo cociné"`, nutrición y ofertas. |
| **Secuencia Integral** | [sequence-cooking-flow.md](sequence-cooking-flow.md) | [sequence-cooking-flow.png](images/sequence-cooking-flow.png) | Interacción paso a paso entre *UI*, servicios locales, `/api/parse-receipt`, `/api/sales` y `NutritionService`. |

> **Nota sobre ER Diagram:** Food Friend no utiliza una base de datos relacional ni ORM; el almacenamiento local se realiza mediante entidades serializadas en JSON en `SharedPreferences`. El diagrama Entidad-Relación de los modelos de dominio se mantiene en [`modelos_datos.md`](../readme/modelos_datos.md).
