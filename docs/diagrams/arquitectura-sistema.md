# Diagrama de Arquitectura General (Vista Resumen)

Diagrama compacto del sistema actualizado para la portada del repositorio (`README.md`), reflejando los 9 módulos funcionales, persistencia local *Offline-First*, los 6 *endpoints* *serverless* de Vercel, el *cron* diario, *Vercel Blob* y los supermercados *VTEX IO* de Guatemala.

![Arquitectura General del Sistema](images/arquitectura-sistema.png)

```mermaid
flowchart TB
    User["Usuario (Web y Android)"]

    subgraph Client ["Frontend Cliente (Flutter Material 3 — Offline-First)"]
        UI["Vistas y Modos: Onboarding (Simple/Completa/Personalizada), Inicio (Guia 2 pasos),<br/>Despensa, Compras, Recetas, Planificador 2-7d, Gestion, Nutricion, Ofertas y Ajustes"]
        Services["Servicios y Motores Locales: Catalogo 195+, Recetario 51, Planificador Multi-Dia,<br/>Comparador GTQ vs. Domicilio, Reemplazos, Historial y Nutricion Determinista"]
        Storage[("SharedPreferences (Local): Despensa, Por comprar, Historial, Metas, Precios GTQ y Cache")]
        UI --> Services
        Services --> Storage
    end

    subgraph Backend ["Backend Proxy (Vercel Serverless Functions)"]
        API["AI y Recetas: /api/recipes, /api/detect-fridge,<br/>/api/parse-receipt y /api/health"]
        SalesAPI["Ofertas y Cron Diario (06:00 UTC):<br/>/api/sales y /api/refresh-sales"]
    end

    subgraph External ["Servicios Externos y Almacenamiento"]
        Gemini["Google Gemini 3.8 Flash<br/>Vision multimodal y recetas IA"]
        MealDB["TheMealDB REST API<br/>Respaldo secundario"]
        Blob[("Vercel Blob<br/>Cache diario GTQ")]
        VTEX["La Torre y Walmart GT<br/>Ofertas VTEX IO (GTQ)"]
    end

    User --> UI
    Services -->|HTTPS JSON / Base64| API
    Services -->|HTTPS GET| SalesAPI
    API -->|Inferencia primaria| Gemini
    API -->|Fallback secundario| MealDB
    SalesAPI -->|Lee / actualiza| Blob
    SalesAPI -->|Scraping diario| VTEX
```
