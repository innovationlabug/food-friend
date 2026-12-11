# Diagrama de Contexto del Sistema (C4 Context)

Vista de alto nivel que muestra a los usuarios de **Food Friend**, los límites del sistema y los servicios externos con los que interactúa.

![Diagrama C4 Context](images/c4-context.png)

```mermaid
C4Context
    title Diagrama de Contexto del Sistema — Food Friend

    Person(user, "Usuario del Hogar", "Gestiona despensa, escanea fotos/facturas GTQ y cocina.")

    System(foodFriend, "Food Friend", "App Flutter Offline-First + Proxy Serverless Vercel.")

    System_Ext(gemini, "Google Gemini 3.8 Flash", "Vision multimodal y recetas IA.")
    System_Ext(mealdb, "TheMealDB API", "Respaldo tradicional de recetas.")
    System_Ext(vtex, "La Torre y Walmart GT", "Ofertas vigentes GTQ (VTEX IO).")
    System_Ext(blob, "Vercel Blob", "Cache diario de ofertas GTQ.")

    Rel(user, foodFriend, "Usa app Web/Android")
    Rel(foodFriend, gemini, "Prompts e imagenes")
    Rel(foodFriend, mealdb, "Fallback recetas")
    Rel(foodFriend, vtex, "Scraping cron diario")
    Rel(foodFriend, blob, "Lee/escribe ofertas")

    UpdateLayoutConfig($c4ShapeInRow="4", $c4BoundaryInRow="1")
```

## Notas
- La aplicación cliente nunca llama directamente a Gemini ni almacena credenciales (`GEMINI_API_KEY` y `BLOB_READ_WRITE_TOKEN` residen únicamente en las funciones serverless `/api/*`).
- Todas las funciones centrales (*Modo Simple*, recetario de 51 platillos, catálogo de 195+ ingredientes, comparativo base en `GTQ`, historial y motor nutricional) funcionan **sin conexión** en el dispositivo.
