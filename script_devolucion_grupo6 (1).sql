-- ============================================================================
-- GRUPO 6: REGISTRO DE UNA DEVOLUCIÓN (ACTIVIDAD PRÁCTICA DE SQL)
-- Base de datos: Biblioteca (SQLite)
-- ============================================================================

-- 0. CREACIÓN DE TABLAS E INSERCIÓN DE DATOS INICIALES
CREATE TABLE IF NOT EXISTS estudiantes (
    id_estudiante INTEGER PRIMARY KEY,
    nombre TEXT NOT NULL,
    carrera TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS libros (
    id_libro INTEGER PRIMARY KEY,
    titulo TEXT NOT NULL,
    categoria TEXT NOT NULL,
    disponibles INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS prestamos (
    id_prestamo INTEGER PRIMARY KEY,
    id_estudiante INTEGER NOT NULL,
    id_libro INTEGER NOT NULL,
    fecha_prestamo TEXT NOT NULL,
    fecha_limite TEXT NOT NULL,
    fecha_devolucion TEXT,
    FOREIGN KEY (id_estudiante) REFERENCES estudiantes(id_estudiante),
    FOREIGN KEY (id_libro) REFERENCES libros(id_libro)
);

DELETE FROM prestamos;
DELETE FROM libros;
DELETE FROM estudiantes;

INSERT INTO estudiantes VALUES
(1, 'Ana Torres', 'Sistemas'),
(2, 'Luis Rojas', 'Redes'),
(3, 'Mia León', 'Sistemas'),
(4, 'Joel Ruiz', 'Redes'),
(5, 'Eva Soto', 'Sistemas');

INSERT INTO libros VALUES
(101, 'Introducción a SQL', 'Tecnología', 2),
(102, 'Diseño de sistemas', 'Tecnología', 0),
(103, 'Redes básicas', 'Tecnología', 3),
(104, 'Gestión de proyectos', 'Gestión', 1),
(105, 'Comunicación efectiva', 'Comunicación', 2);

INSERT INTO prestamos VALUES
(1, 1, 101, '2026-11-10', '2026-11-17', NULL),
(2, 2, 102, '2026-11-12', '2026-11-19', NULL),
(3, 3, 104, '2026-11-12', '2026-11-19', '2026-11-18'),
(4, 1, 103, '2026-11-15', '2026-11-22', NULL),
(5, 4, 102, '2026-11-09', '2026-11-16', '2026-11-18'),
(6, 2, 105, '2026-11-14', '2026-11-21', NULL);

-- ============================================================================
-- PASO 1: IDENTIFICAR EL PRÉSTAMO ANTES DE LA DEVOLUCIÓN
-- ============================================================================
SELECT
    p.id_prestamo,
    CASE
        WHEN p.fecha_devolucion IS NULL THEN 'Activo'
        ELSE 'Devuelto'
    END AS estado,
    l.titulo,
    l.disponibles
FROM prestamos AS p
JOIN libros AS l
    ON p.id_libro = l.id_libro
WHERE p.id_prestamo = 1;

-- ============================================================================
-- PASO 2: REGISTRAR LA DEVOLUCIÓN DENTRO DE UNA TRANSACCIÓN
-- ============================================================================
BEGIN TRANSACTION;

UPDATE prestamos
SET fecha_devolucion = '2026-11-20'
WHERE id_prestamo = 1
  AND fecha_devolucion IS NULL;

-- Nota: En SQLite se usa changes(), en SQL Server se usa @@ROWCOUNT
SELECT changes() AS filas_actualizadas;

UPDATE libros
SET disponibles = disponibles + 1
WHERE id_libro = 101;

-- Verificación dentro de la transacción (debe mostrar 3 disponibles)
SELECT
    p.id_prestamo,
    p.fecha_devolucion,
    l.titulo,
    l.disponibles
FROM prestamos AS p
JOIN libros AS l
    ON p.id_libro = l.id_libro
WHERE p.id_prestamo = 1;

-- ============================================================================
-- PASO 3: EJECUTAR ROLLBACK Y VERIFICAR EL ESTADO FINAL
-- ============================================================================
ROLLBACK;

SELECT
    p.id_prestamo,
    CASE
        WHEN p.fecha_devolucion IS NULL THEN 'Activo'
        ELSE 'Devuelto'
    END AS estado,
    p.fecha_devolucion,
    l.titulo,
    l.disponibles
FROM prestamos AS p
JOIN libros AS l
    ON p.id_libro = l.id_libro
WHERE p.id_prestamo = 1;
