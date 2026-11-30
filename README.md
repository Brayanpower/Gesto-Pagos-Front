# Gesto-Pagos-Front · GestoPago Banca Digital

Aplicación multiplataforma (**Web, Android e iOS**) desarrollada en **Flutter 3 / Dart 3** bajo **Clean Architecture**, gestión reactiva de estado con **Riverpod 3 (`Notifier`)**, navegación protegida con **GoRouter** y cliente HTTP **Dio**, integrada por defecto con el backend en `https://hassani-1-0-1.onrender.com`.

---

## 1. Arquitectura Modular (`lib/`)

```text
lib/
├── core/
│   ├── config/      # AppConfig (API_BASE_URL por env) y ApiEndpoints
│   ├── errors/      # Excepciones tipadas (409 SESION_ACTIVA_EXISTENTE, 504 UPC, 400, 423, 429)
│   ├── network/     # DioClient, AuthInterceptor (Bearer + refresh lock) y SafeLogInterceptor
│   ├── storage/     # SecureTokenStorage (flutter_secure_storage, nunca contraseñas)
│   ├── theme/       # Paleta corporativa Banorte (#EB0029, #1C1F26, #F4F6F9) y Material 3
│   ├── utils/       # Validadores espejo del backend y formateadores MXN/fecha/enmascarado
│   └── widgets/     # ResponsiveShell (BottomNav / Rail / Sidebar Web), StatusBadge, AppFeedback
├── domain/
│   ├── entities/    # UserSession, AuthOutcome, ClienteProfile, CuentaAhorro, CatalogProduct, etc.
│   └── repositories/# Contratos abstractos Auth, Banking, Catalog, Payment
├── data/
│   ├── models/      # Serialización/deserialización JSON explícita por módulo
│   ├── datasources/ # Consumo REST con Dio y timeouts extendidos para Render/GestoPago
│   └── repositories/# Implementaciones conectadas al backend real
└── presentation/
    ├── providers/   # authProvider, bankingProvider, catalogProvider, paymentProvider, historyProvider
    ├── router/      # GoRouter con guards de autenticación, MFA y rol (CLIENTE / ADMIN)
    └── screens/     # Login, MFA (QR TOTP + Email OTP), Recuperación 2FA, Onboarding, Dashboard, Catálogo, Checkout, Historial y Perfil
```

---

## 2. Decisiones de Seguridad Implementadas

1. **Validación 2FA y Exclusividad de Sesión en Servidor**:
   - El frontend **nunca** valida OTP localmente ni confía en banderas locales para sesión única. Hasta que el backend confirma el segundo factor (`POST /auth/totp/verificar` o `canalMfa: "EMAIL"`), el servidor no emite JWT.
   - Si ya existe sesión activa en otra plataforma, el backend responde **HTTP `409 SESION_ACTIVA_EXISTENTE`**; la app muestra dispositivo, IP y fecha previa permitiendo elegir **"Cerrar sesión anterior"** (`forzarCierreSesionAnterior=true`). En el otro dispositivo, el siguiente request o refresh recibe `401` y redirige automáticamente a `/login`.
2. **Almacenamiento y Logs Seguros**:
   - Solo se guardan tokens JWT/refresh y metadatos básicos en `flutter_secure_storage`; las contraseñas nunca se persisten.
   - `SafeLogInterceptor` únicamente imprime método/ruta/estatus en modo debug.
3. **Compras Protegidas contra Duplicidad**:
   - Cada intento de compra genera un `Idempotency-Key` (`UUID v4`) enviado en header y cuerpo, bloquea el botón durante la solicitud y distingue entre `EXITOSA`, `RECHAZADA`, `PENDIENTE_CONCILIACION` (con botón directo **"Verificar / conciliar estado real"** vía `POST /servicios/pagos/{upc}/conciliar`) y errores de comunicación.

---

## 3. Ejecución Local (Web y Móvil)

```bash
flutter pub get
flutter analyze
flutter test

# Web (puertos 3000 u 8080 permitidos por defecto en CORS del backend)
flutter run -d chrome --web-port 3000

# Apuntando a local u otro entorno si se requiere:
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8080

# Build de producción Web:
flutter build web --release
```
