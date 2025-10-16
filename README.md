Mini CRM - Sistema de Gestión de Relaciones con Clientes

<div align="center">

https://img.shields.io/badge/Flutter-3.19-blue?logo=flutter

https://img.shields.io/badge/Dart-3.0-blue?logo=dart

https://img.shields.io/badge/Platform-Android%2520%257C%2520Linux%2520%257C%2520Windows-green

https://img.shields.io/badge/License-MIT-yellow

Sistema CRM móvil y de escritorio desarrollado con Flutter

Gestiona contactos, oportunidades y actividades comerciales en una sola app

</div>

🚀 Características Principales

🔐 Autenticación Segura

Registro y Login con validación de email

Google Sign-In integrado (modo simulado/real)

Recuperación de contraseña con tokens seguros

Sesiones persistentes con Shared Preferences

👥 Gestión de Contactos

CRUD completo de clientes y prospectos

Búsqueda en tiempo real por nombre, empresa o email

Campos completos: nombre, empresa, email, teléfono

Validación robusta de datos de entrada

💼 Pipeline de Ventas

Tablero Kanban con drag & drop entre etapas

5 etapas de venta: Nueva → Calificada → Propuesta → Ganada/Perdida

Filtros avanzados por etapa, fecha y búsqueda

Vista lista y kanban intercambiables

📅 Actividades Comerciales

3 tipos de actividades: Notas, Llamadas, Reuniones

Recordatorios programables con notificaciones

Vinculación con contactos y oportunidades

Notificaciones locales incluso después de reinicio

🎨 Experiencia de Usuario

Tema claro/oscuro configurable

Multiidioma Español/Inglés

Interfaz responsive para móviles y tablets

Navegación intuitiva con drawer y tabs

📊 Funcionalidades Avanzadas

Base de datos local SQFlite (funciona offline)

Sincronización en segundo plano con sistema de outbox

Exportación CSV de oportunidades con filtros

Dashboard con estadísticas en tiempo real

🛠️ Tecnologías Utilizadas

Framework: Flutter 3.19 + Dart 3.0

Base de datos: SQFlite con migraciones

Estado: Provider para gestión reactiva

Autenticación: Google Sign-In + JWT simulado

Notificaciones: Flutter Local Notifications

Almacenamiento: Shared Preferences

UI: Material Design 3 + Custom Themes

Herramientas: Device Preview para testing

📦 Instalación y Uso

Prerrequisitos

Flutter 3.19 o superior

Android SDK para build móvil

Git para control de versiones

Instalación Rápida

bash

# Clonar el repositoriogit clone https://github.com/tu-usuario/mini-crm.gitcd mini-crm# Instalar dependencias

flutter pub get# Ejecutar en modo desarrollo

flutter run

Build para Distribución

bash

# APK para Android

flutter build apk --release# App Bundle (para stores)

flutter build appbundle --release# Linux Desktop

flutter build linux --release# Windows Desktop  

flutter build windows --release

Credenciales de Demo

Para probar la app rápidamente:

text

📧 Email: admin@crm.com

🔑 Contraseña: 123456

El Google Sign-In funciona en modo simulado, perfecto para testing.

🏗️ Arquitectura del Proyecto

text

lib/

├── core/                 # Lógica de negocio

│   ├── models/          # Modelos de datos

│   ├── services/        # Servicios principales

│   └── utils/           # Utilidades

├── data/                # Capa de datos

│   └── models/          # Entidades y DTOs

├── presentation/        # Capa de presentación

│   ├── auth/           # Autenticación

│   ├── contacts/       # Gestión de contactos  

│   ├── opportunities/  # Pipeline de ventas

│   ├── activities/     # Actividades programadas

│   ├── home/           # Dashboard principal

│   ├── settings/       # Configuración

│   └── shared/         # Componentes comunes

└── main.dart           # Punto de entrada

Patrones de Diseño Implementados

Provider: Para gestión de estado global

Repository: Para abstracción de datos

Service Locator: Para inyección de dependencias

Observer: Para notificaciones de cambios

Factory: Para creación de objetos complejos

🎯 Flujo de Trabajo Recomendado

Registrarse o usar las credenciales demo

Agregar contactos desde el módulo correspondiente

Crear oportunidades vinculadas a contactos existentes

Mover oportunidades entre etapas en el tablero Kanban

Programar actividades con recordatorios

Exportar datos en CSV cuando sea necesario

Personalizar tema e idioma en configuración

🔧 Configuración Avanzada

Variables de Entorno

Crea un archivo .env en la raíz:

env

# Email (para producción)

SENDGRID_API_KEY=tu_api_key

FROM_EMAIL=noreply@minicrm.com



# Base de datos

DB_NAME=mini_crm.db

DB_VERSION=7

Configuración de Notificaciones

La app solicita permisos para:

Notificaciones locales para recordatorios

Ejecución en segundo plano para sync

Persistencia después del reinicio

Sincronización

El sistema de sync funciona con:

Outbox pattern para operaciones pendientes

Reintentos exponenciales en caso de error

Resolución de conflictos por timestamp

Limpieza automática de registros antiguos

📸 Capturas de la Aplicación

<div align="center">

###  Login
<img src="screenshots/login.png" width="200" alt="Dashboard Mini CRM">
<img src="screenshots/login1.png" width="200" alt="Dashboard Mini CRM">

###  Gestión de Contactos  
<img src="screenshots/contactos.png" width="200" alt="Lista de Contactos">

### Oportunidades
<img src="screenshots/oportunidades.png" width="200" alt="Dashboard Mini CRM">

### Tablero Kanban
<img src="screenshots/tabla.png" width="200" alt="Pipeline de Ventas">

### Filtro
<img src="screenshots/filtro.png" width="200" alt="Dashboard Mini CRM">

### Activides
<img src="screenshots/actividades.png" width="200" alt="Dashboard Mini CRM">

### Configuracion
<img src="screenshots/configuracion.png" width="200" alt="Dashboard Mini CRM">

</div>


DashboardContactosKanbanhttps://via.placeholder.com/200x400/4A90E2/FFFFFF?text=Dashboardhttps://via.placeholder.com/200x400/50E3C2/FFFFFF?text=Contactoshttps://via.placeholder.com/200x400/9013FE/FFFFFF?text=Kanban



ActividadesLoginConfiguraciónhttps://via.placeholder.com/200x400/B8E986/FFFFFF?text=Actividadeshttps://via.placeholder.com/200x400/D0021B/FFFFFF?text=Loginhttps://via.placeholder.com/200x400/F5A623/FFFFFF?text=Configuraci%C3%B3n

</div>

## 🧪 Datos de Prueba

Incluimos un archivo CSV de ejemplo para probar la funcionalidad de exportación:

### 📊 Archivo de Ejemplo
- **📁 Ubicación**: [`samples/oportunidades_ejemplo.csv`](samples/oportunidades_ejemplo.csv)
- **📏 Contenido**: 6 oportunidades de venta con diferentes etapas
- **🎯 Propósito**: Probar la funcionalidad de exportación/importación

### 🔄 Cómo Usarlo
1. **Ejecuta la app** y crea algunos contactos primero
2. **Ve al módulo de Oportunidades**
3. **Usa la función de Exportar CSV**
4. **Compara** con nuestro archivo de ejemplo

### 📈 Estructura del CSV
```csv
title,contact,stage,amount,probability,closeDate
"Proyecto App Móvil","Maria Gonzalez","Proposal",15000,75,"2024-02-15T00:00:00.000"

🐛 Solución de Problemas Comunes

Error de Base de Datos

bash

flutter clean

flutter pub get

Problemas de Build

bash

# Verificar entorno

flutter doctor# Reconstruir

flutter build apk --debug

Notificaciones No Funcionan

Verificar permisos en ajustes del dispositivo

Reiniciar la aplicación

Verificar que la fecha/hora del dispositivo sea correcta


📄 Licencia

Este proyecto está bajo la Licencia MIT. Ver el archivo LICENSE para más detalles.

🏆 Reconocimientos

Equipo de Flutter por el excelente framework

Comunidad de desarrolladores Dart

Contribuidores de los paquetes utilizados

Material Design por el sistema de diseño

<div align="center">
