# Food Friend

**Aplicación Web en vivo:** [https://food-friend-nine.vercel.app/](https://food-friend-nine.vercel.app/)

**Food Friend** es un asistente inteligente de cocina, compras y nutrición diseñado para hogares en Guatemala y Latinoamérica. Permite administrar los ingredientes disponibles en casa, organizar una lista de compras independiente, descubrir recetas saludables con variaciones culinarias y recibir consejos nutricionales personalizados a partir de las comidas preparadas, operando de forma rápida, privada y con soporte sin conexión (*Offline-First*) en **Web** y **Android**.

---

## Capturas de Pantalla de las Vistas Principales

| Selección de Modo (*Onboarding*) | Pantalla Principal | Mis Ingredientes (Despensa) | Agregar Ingrediente |
| :---: | :---: | :---: | :---: |
| ![Selección de Modo](docs/readme/screenshots/00_seleccion_modo.png) | ![Pantalla Principal](docs/readme/screenshots/01_pantalla_principal.png) | ![Ingredientes Disponibles](docs/readme/screenshots/02_ingredientes_disponibles.png) | ![Agregar Ingrediente](docs/readme/screenshots/03_agregar_ingrediente.png) |

| Escaneo de Refrigerador | Escaneo de Factura (`GTQ`) | Recetas Sugeridas | Detalle y Ahorro (`GTQ`) |
| :---: | :---: | :---: | :---: |
| ![Escaneo de Refrigerador](docs/readme/screenshots/04_escaneo_refrigerador.png) | ![Escaneo de Factura](docs/readme/screenshots/05_escaneo_factura.png) | ![Sugerencias de Recetas](docs/readme/screenshots/06_sugerencias_recetas.png) | ![Detalle de Receta](docs/readme/screenshots/07_detalle_receta.png) |

| Planificador Multi-Día | Gestión de Recetas | Lista de Compras (*Por comprar*) | Ofertas de Supermercado |
| :---: | :---: | :---: | :---: |
| ![Planificador Multi-Día](docs/readme/screenshots/12_planificador_multidia.png) | ![Gestión de Recetas](docs/readme/screenshots/08_gestion_recetas.png) | ![Lista de Compras](docs/readme/screenshots/09_lista_compras.png) | ![Ofertas de Supermercado](docs/readme/screenshots/13_ofertas_supermercado.png) |

| Consejos de Nutrición | Configuración y Modos |
| :---: | :---: |
| ![Consejos de Nutrición](docs/readme/screenshots/10_consejos_nutricion.png) | ![Configuración](docs/readme/screenshots/11_configuracion.png) |

---

## Funcionalidades Principales

- **Gestión de Despensa y Taxonomía Local:** Catálogo de **195+ ingredientes** organizados con las clasificaciones cotidianas de supermercados guatemaltecos, búsqueda predictiva con tolerancia a errores tipográficos y exploración jerárquica en $\le 4$ niveles.
- **Escaneo Inteligente por Fotografía:** Detección multimodal de alimentos en refrigeradores/alacenas y extracción automática de productos comestibles y precios en Quetzales (`GTQ` / `Q`) desde facturas de supermercado mediante **Gemini 3.8 Flash**.
- **Lista de Compras Independiente y Sugerencias Inteligentes:** Separación entre inventario en casa (*Mis ingredientes*) y compras pendientes (*Por comprar*), transferencia en 1 toque (`Comprado` / `Descartar`) y sugerencias basadas en recetas favoritas, historial y metas de salud.
- **Descubrimiento de Recetas, Planificador Multi-Día e IA Bajo Demanda:** Recetario local de **51 platillos saludables** (23 recetas base y 28 extendidas), filtros por categoría y tiempo total de cocción (`≤ 20`, `≤ 40`, `≤ 60 min`), visor de variaciones para *meal prep* (`"Ver variaciones"`), planificador multi-día (`2–7 días`), reemplazos prácticos de ingredientes y generación bajo demanda (`"Generar más recetas con IA"`) con respaldo multinivel.
- **Comparación Económica (`GTQ`) y Nutricional vs. Pedir a Domicilio:** Cálculo local de costo por porción en casa (`Q / porción`) a partir de facturas escaneadas, ofertas de supermercados (`/api/sales`) y tabla base en Quetzales, comparado contra referencias reales de restaurantes y *delivery* en Guatemala junto con indicadores de calidad nutricional.
- **Historial Culinario, Metas de Salud y Consejos de Nutrición:** Registro diario con idempotencia (`"Lo cociné"`) y descuento rápido de despensa (`"¿Qué se te acabó?"`), marcas de preferencia (*Favorita*, *Me gustó*, *No me gustó*, *Nunca*), metas de salud con *tooltips* por receta y motor determinista para alertar exceso de embutidos, vitaminas faltantes y combinaciones de proteína vegetal completa.
- **Modos de Experiencia (`Simple`, `Completa` y `Personalizada`) *(en revisión UI/UX)*:** Selector inicial guiado (`ModeSelectionScreen`) y controles granulares en **Configuración** para alternar entre funciones esenciales siempre activas (*Simple*: despensa, lista de compras, búsqueda manual y recetas locales) y 10 funciones opcionales organizadas en 4 categorías (*IA*, *Planificación y asistencia*, *Salud y nutrición*, *Precios y ofertas*), activas en *Completa* o configurables por categoría/función en *Personalizada* (pendiente de validación completa con usuarios).

---

## Diagrama de Arquitectura

```mermaid
flowchart TB
    User["Usuario (Web y Android)"]

    subgraph Client ["Frontend Cliente (Flutter Material 3)"]
        UI["Vistas Reactivas y Adaptativas<br/>Modos (Simple/Completa/Personalizada), Inicio, Despensa, Compras, Recetas, Planificador, Gestion, Nutricion y Ajustes"]
        Services["Servicios y Motores Locales<br/>Catalogo (195+ items), Recetario (51 recetas), Planificador Multi-Dia, Precios GTQ, Historial y Nutricion Determinista"]
        Storage[("Persistencia Local (SharedPreferences)<br/>Operacion Offline-First sin cuenta obligatoria")]
        UI --> Services
        Services --> Storage
    end

    subgraph Backend ["Backend Proxy de Seguridad (Vercel Serverless Functions)"]
        API["Endpoints /api/recipes, /api/detect-fridge, /api/parse-receipt, /api/sales, /api/refresh-sales<br/>Proteccion de GEMINI_API_KEY, validacion de payloads y cache de ofertas"]
    end

    subgraph External ["Servicios Externos"]
        Gemini["Google Gemini 3.8 Flash (@google/genai)<br/>Vision multimodal y recetas bajo demanda"]
        MealDB["TheMealDB REST API<br/>Respaldo secundario de recetas"]
    end

    User --> UI
    Services -->|Solicitudes HTTPS JSON / Base64| API
    API -->|Inferencia primaria| Gemini
    API -->|Fallback secundario| MealDB
```

---

## Comparativa Competitiva y Estado de Implementación

Resumen comparativo basado en [`COMPETITIVE_ANALYSIS.md`](docs/readme/COMPETITIVE_ANALYSIS.md) frente a alternativas internacionales (*SuperCook*, *Cookpad*, *Samsung Food*, *KitchenPal* y *PlantJammer*):

| Característica / Capacidad | Alternativas Actuales (*SuperCook*, *Cookpad*, *KitchenPal*) | Food Friend | Estado en Food Friend |
| :--- | :--- | :--- | :---: |
| **Enfoque en Guatemala y Latinoamérica** | Catálogos centrados en EE. UU. y Europa | Ingredientes, platillos y léxico de supermercados guatemaltecos | **Implementado** |
| **Búsqueda de recetas por ingredientes disponibles** | Sí (principalmente en inglés o por comunidad) | Algoritmo de coincidencia + 51 recetas locales + IA bajo demanda | **Implementado** |
| **Inventario de despensa local (*Mis ingredientes*)** | Requiere cuenta en la nube o suscripción | Almacenamiento local inmediato y privado en el dispositivo | **Implementado** |
| **Escaneo fotográfico de refrigerador / despensa** | Limitado o restringido a planes de pago | Visión multimodal con Gemini 3.8 Flash ordenada por certeza | **Implementado** |
| **Escaneo de facturas de supermercado locales** | No reconocen abreviaturas *POS* de Guatemala | Extracción de alimentos y montos en Quetzales (`GTQ` / `Q`) | **Implementado** |
| **Lista de compras conectada a recetas y nutrición** | Básica o desconectada de la nutrición | Pestaña *Por comprar* con transferencia en 1 toque (`Comprado` / `Descartar`) y sugerencias inteligentes | **Implementado** |
| **Variaciones de recetas y planificador multi-día** | Sólo en herramientas de pago (*PlantJammer*) | Visor de variaciones, intercambio de ingredientes y planificador de `2–7 días` | **Implementado** |
| **Historial de cocina y preferencias de usuario** | Básico (solo guardado de favoritos) | Registro `"Lo cociné"` con descuento de despensa e impacto en *ranking* | **Implementado** |
| **Metas de salud y consejos nutricionales reales** | Calculadoras pasivas de calorías | Metas configurables, *tooltips* por receta, alertas de embutidos, vitaminas y proteínas completas | **Implementado** |
| **Comparación de ahorro (`GTQ`) y nutrición vs. domicilio** | No disponible | Costo por porción en casa (`Q`) frente a menús locales a domicilio y calidad nutricional | **Implementado** |
| **Modos de experiencia (`Simple` / `Completa` / `Personalizada`)** | Interfaces rígidas | Selector inicial y toggles por categoría/función en Configuración *(pendiente de pruebas completas)* | **Implementado *(en revisión UI/UX)*** |
| **Operación *Offline-First* y sin cuenta obligatoria** | Exigen conexión permanente e inicio de sesión | Catálogo, recetario, historial y nutrición 100% funcionales sin red | **Implementado** |
| **Seguimiento y alertas de fechas de vencimiento** | Disponible en *KitchenPal* | Modelo de datos preparado (`expirationDate`); interfaz de alertas programada | **Pendiente** |
| **Filtros por tiempo máximo de cocción** | Disponible en *SuperCook* | Filtros por tiempo total (`≤ 20 min`, `≤ 40 min`, `≤ 60 min`, `Todos`) combinables con categoría | **Implementado** |
| **Notificaciones por cercanía (*GPS* local) a mercados** | No disponible en competidores | Fuera del alcance actual; no se implementará | **No implementado (Descartado)** |
| **Detección de ofertas locales vía *web scraping*** | No disponible en Guatemala | Ofertas programadas en Vercel (`/api/sales` + Vercel Blob) para La Torre y Walmart GT con precios en `GTQ` | **Implementado** |

---

## Guía Rápida de Inicio

### 1. Instalar Dependencias
```powershell
git clone https://github.com/innovationlabug/food-friend.git
cd food-friend
flutter pub get
npm install
```

### 2. Configurar Variables de Entorno
Cree un archivo `.env.local` en la raíz a partir de `.env.example`:
```env
GEMINI_API_KEY=tu_clave_de_google_ai_studio
BLOB_READ_WRITE_TOKEN=tu_token_de_vercel_blob
PORT=3000
```

### 3. Ejecutar en Desarrollo Local
```powershell
# Inicia simultáneamente el proxy API (puerto 3000) y Flutter Web (puerto 8080)
.\serve.ps1
# Alternativas: serve.bat o npm run dev
```

### 4. Ejecutar Pruebas
```powershell
flutter analyze
npm run typecheck
flutter test
```

### 5. Desplegar en Producción
- **Web y *Serverless Functions* (Vercel):** Disponible en [https://food-friend-nine.vercel.app/](https://food-friend-nine.vercel.app/). Importe el repositorio en Vercel (el archivo `vercel.json` y `scripts/build-vercel.sh` compilan Flutter Web, publican `/api/*` y programan el *cron* diario `/api/refresh-sales` automáticamente) o ejecute `npx vercel --prod`. Configure `GEMINI_API_KEY` y `BLOB_READ_WRITE_TOKEN` en las variables de entorno del proyecto.
- **Android (`APK`):** Ejecute `flutter build apk --release` para generar el instalador en `build/app/outputs/flutter-apk/app-release.apk`.

---

## Documentación Detallada (`docs/readme/`)

Para consultar los detalles técnicos de implementación, diagramas adicionales y guías completas, revise los siguientes documentos en `docs/readme/`:

1. [**Arquitectura del Sistema (`arquitectura.md`)**](docs/readme/arquitectura.md): Diagramas *C4 Context*, *C4 Container*, grafo de dependencias entre módulos y flujos de secuencia.
2. [**Entrada de Ingredientes y Lista de Compras (`ADD_INGREDIENTS.md`)**](docs/readme/ADD_INGREDIENTS.md): Implementación del catálogo de 195+ ingredientes, taxonomía de supermercado, escaneo de refrigerador/facturas y lista *Por comprar*.
3. [**Descubrimiento, Variaciones y Gestión de Recetas (`GET_RECIPES.md`)**](docs/readme/GET_RECIPES.md): Algoritmo de coincidencia, 51 recetas locales, variaciones culinarias, planificador multi-día, reemplazos, IA bajo demanda e historial `"Lo cociné"`.
4. [**Consejos de Nutrición (`NUTRITION_TIPS.md`)**](docs/readme/NUTRITION_TIPS.md): Reglas deterministas de evaluación nutricional (embutidos, vitaminas y proteínas completas), metas de salud e integración con compras.
5. [**Modelos de Datos (`modelos_datos.md`)**](docs/readme/modelos_datos.md): Diagrama Entidad-Relación (*ER*) y especificación de todas las entidades de dominio.
6. [**Llamadas a *LLM* y Estrategia de Respaldo (`llamadas_llm.md`)**](docs/readme/llamadas_llm.md): Diseño de *prompts*, seguridad del *proxy* y degradación elegante (*fallbacks*).
7. [**Guía de Instalación, Ejecución y Despliegue (`guia_instalacion_despliegue.md`)**](docs/readme/guia_instalacion_despliegue.md): Instrucciones completas para desarrollo local, despliegue en Vercel (incluyendo organizaciones de GitHub en capa gratuita) y compilación de *APK*.
8. [**Estrategia y Reporte de Pruebas (`pruebas.md`)**](docs/readme/pruebas.md): Pirámide de pruebas y desglose de pruebas unitarias, de *widgets*, *backend* e integración *end-to-end*.
9. [**Catálogo de Funciones Implementadas (`IMPLEMENTED_FEATURES.md`)**](docs/readme/IMPLEMENTED_FEATURES.md): Desglose de funciones esenciales vs. opcionales (*Simple* / *Completa* / *Personalizada*).
10. [**Referencias de Costo a Domicilio (`comparacion-domicilio-gtq.md`)**](docs/readme/comparacion-domicilio-gtq.md): Tabla calibrada en Quetzales (`GTQ`) con referencias reales de restaurantes y plataformas de entrega en Guatemala.
11. [**Factibilidad y Arquitectura de Ofertas (`supermarket-sales-feasibility.md`)**](docs/readme/supermarket-sales-feasibility.md): Análisis técnico de endpoints *VTEX IO* de La Torre y Walmart Guatemala y arquitectura de caché programado en Vercel Blob.
12. [**Análisis Competitivo (`COMPETITIVE_ANALYSIS.md`)**](docs/readme/COMPETITIVE_ANALYSIS.md): Matriz comparativa frente a alternativas regionales y globales y diferenciadores estratégicos para Guatemala.

*(Los reportes históricos generados tras implementaciones puntuales de fases anteriores se archivan en `docs/reports/`.)*
