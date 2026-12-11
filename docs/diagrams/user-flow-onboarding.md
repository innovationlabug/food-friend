# Flujo de Usuario: Onboarding y Primeros 2 Minutos

Recorrido inicial del usuario desde el primer arranque de **Food Friend** hasta su primera recomendación de receta con ahorro en Quetzales (`GTQ`), incluyendo la selección de modo de experiencia y la guía en 2 pasos de la pantalla principal.

![Flujo de Usuario: Onboarding y Primeros 2 Minutos](images/user-flow-onboarding.png)

```mermaid
flowchart TD
    Start(["Abre Food Friend por primera vez"]) --> ModeCheck{"Ya completo seleccion<br/>de modo?"}
    ModeCheck -->|No| ModeSelect["ModeSelectionScreen: Elige modo inicial"]
    ModeCheck -->|Si| Home["HomeScreen: Pantalla principal"]

    ModeSelect --> Simple["Simple: Despensa, Compras,<br/>Busqueda y 51 Recetas Locales"]
    ModeSelect --> Full["Completa: Todas las 10 funciones<br/>(IA, Planificador, Nutricion, Ofertas, GTQ)"]
    ModeSelect --> Custom["Personalizada: Activa categorias<br/>o funciones especificas"]

    Simple --> Home
    Full --> Home
    Custom --> Home

    Home --> PathCheck{"Estado de guia inicial"}
    PathCheck -->|Paso 1: Agregar| Step1["Paso 1 de 2: Agrega tus ingredientes<br/>Resalta Agregar ingredientes y Despensa"]
    PathCheck -->|Paso 2: Cocinar| Step2["Paso 2 de 2: Elige que cocinar hoy<br/>Resalta Que cocino hoy?"]
    PathCheck -->|Omitida / Completada| NormalHome["Inicio sin resaltado<br/>Acceso libre a todos los paneles"]

    Step1 --> Capture{"Metodo de captura"}
    Capture -->|Manual / Categorias| Manual["AddIngredientScreen (195+ items)"]
    Capture -->|Foto refrigerador| Fridge["FridgeScannerScreen (Gemini Vision)"]
    Capture -->|Factura supermercado| Receipt["ReceiptScannerScreen (Alimentos + GTQ)"]
    Manual --> PantrySaved["Guardado en Mis ingredientes"]
    Fridge --> PantrySaved
    Receipt --> PantrySaved

    PantrySaved --> Step2
    Step2 --> Recipes["RecipeSuggestionsScreen<br/>Coincidencia, metas y ahorro GTQ"]
    Recipes --> Detail["RecipeDetailScreen<br/>Pasos, reemplazos y costo vs. domicilio"]

    NormalHome --> Settings["SettingsScreen: Cambiar modo o<br/>Restablecer guia de inicio"]
    Settings -.->|Restablecer guia| Step1
```

## Notas
- El usuario puede cambiar entre `Simple`, `Completa` y `Personalizada` en cualquier momento desde `Configuración` sin perder sus ingredientes ni su historial.
- Si agrega ingredientes por primera vez durante el `Paso 1`, la guía avanza automáticamente al `Paso 2` para guiarlo hacia `"¿Qué cocino hoy?"`.
