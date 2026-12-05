# ============================================================================
# APLICACIÓN R SHINY - GRUPO 6: REGISTRO DE DEVOLUCIÓN Y TRANSACCIONES SQL
# ============================================================================
# Paquetes requeridos: shiny, DBI, RSQLite
# Instalación: install.packages(c("shiny", "DBI", "RSQLite"))

library(shiny)
library(DBI)
library(RSQLite)

ui <- fluidPage(
  titlePanel("Grupo 6: Simulador de Transacciones SQL - Registro de Devolución"),
  sidebarLayout(
    sidebarPanel(
      h4("Control de Transacción (SQLite)"),
      p("Ejecuta los pasos en orden dentro de la misma sesión:"),
      actionButton("btn_reset", "0. Reiniciar Base de Datos", class = "btn-secondary btn-block"),
      br(), br(),
      actionButton("btn_begin", "1. BEGIN TRANSACTION", class = "btn-info btn-block"),
      br(), br(),
      dateInput("fecha_dev", "Fecha de devolución:", value = "2026-11-20"),
      actionButton("btn_update", "2. Registrar Devolución (Préstamo 1)", class = "btn-primary btn-block"),
      br(), br(),
      actionButton("btn_rollback", "3. Ejecutar ROLLBACK", class = "btn-warning btn-block"),
      br(), br(),
      actionButton("btn_commit", "4. Confirmar (COMMIT)", class = "btn-success btn-block"),
      hr(),
      strong("Estado de la Transacción:"),
      verbatimTextOutput("tx_status")
    ),
    mainPanel(
      h4("Consulta Actual: Préstamo 1 y Libro 101"),
      tableOutput("tabla_estado"),
      h4("Tabla Completa: Préstamos"),
      tableOutput("tabla_prestamos"),
      h4("Tabla Completa: Libros"),
      tableOutput("tabla_libros"),
      h4("Consola SQL Ejecutada"),
      verbatimTextOutput("sql_log")
    )
  )
)

server <- function(input, output, session) {
  con <- dbConnect(RSQLite::SQLite(), ":memory:")
  
  rv <- reactiveValues(
    in_tx = FALSE,
    log = "Sesión SQLite iniciada en memoria.",
    refresh = 0
  )
  
  init_db <- function() {
    if (rv$in_tx) {
      dbExecute(con, "ROLLBACK;")
      rv$in_tx <- FALSE
    }
    dbExecute(con, "DROP TABLE IF EXISTS prestamos;")
    dbExecute(con, "DROP TABLE IF EXISTS libros;")
    dbExecute(con, "DROP TABLE IF EXISTS estudiantes;")
    
    dbExecute(con, "CREATE TABLE estudiantes (id_estudiante INTEGER PRIMARY KEY, nombre TEXT, carrera TEXT);")
    dbExecute(con, "CREATE TABLE libros (id_libro INTEGER PRIMARY KEY, titulo TEXT, categoria TEXT, disponibles INTEGER);")
    dbExecute(con, "CREATE TABLE prestamos (id_prestamo INTEGER PRIMARY KEY, id_estudiante INTEGER, id_libro INTEGER, fecha_prestamo TEXT, fecha_limite TEXT, fecha_devolucion TEXT);")
    
    dbExecute(con, "INSERT INTO estudiantes VALUES (1, 'Ana Torres', 'Sistemas'), (2, 'Luis Rojas', 'Redes'), (3, 'Mia León', 'Sistemas'), (4, 'Joel Ruiz', 'Redes'), (5, 'Eva Soto', 'Sistemas');")
    dbExecute(con, "INSERT INTO libros VALUES (101, 'Introducción a SQL', 'Tecnología', 2), (102, 'Diseño de sistemas', 'Tecnología', 0), (103, 'Redes básicas', 'Tecnología', 3), (104, 'Gestión de proyectos', 'Gestión', 1), (105, 'Comunicación efectiva', 'Comunicación', 2);")
    dbExecute(con, "INSERT INTO prestamos VALUES (1, 1, 101, '2026-11-10', '2026-11-17', NULL), (2, 2, 102, '2026-11-12', '2026-11-19', NULL), (3, 3, 104, '2026-11-12', '2026-11-19', '2026-11-18'), (4, 1, 103, '2026-11-15', '2026-11-22', NULL), (5, 4, 102, '2026-11-09', '2026-11-16', '2026-11-18'), (6, 2, 105, '2026-11-14', '2026-11-21', NULL);")
  }
  
  init_db()
  
  observeEvent(input$btn_reset, {
    init_db()
    rv$log <- paste0(rv$log, "\n> Base de datos reiniciada a valores iniciales.")
    rv$refresh <- rv$refresh + 1
  })
  
  observeEvent(input$btn_begin, {
    if (!rv$in_tx) {
      dbExecute(con, "BEGIN TRANSACTION;")
      rv$in_tx <- TRUE
      rv$log <- paste0(rv$log, "\n> BEGIN TRANSACTION; (Transacción abierta)")
    } else {
      rv$log <- paste0(rv$log, "\n! Ya existe una transacción activa.")
    }
  })
  
  observeEvent(input$btn_update, {
    fecha_str <- as.character(input$fecha_dev)
    q1 <- sprintf("UPDATE prestamos SET fecha_devolucion = '%s' WHERE id_prestamo = 1 AND fecha_devolucion IS NULL;", fecha_str)
    filas <- dbExecute(con, q1)
    rv$log <- paste0(rv$log, "\n> ", q1, "\n  [changes() = ", filas, "]")
    
    if (filas == 1) {
      q2 <- "UPDATE libros SET disponibles = disponibles + 1 WHERE id_libro = 101;"
      dbExecute(con, q2)
      rv$log <- paste0(rv$log, "\n> ", q2, "\n  [Stock incrementado en +1]")
    } else {
      rv$log <- paste0(rv$log, "\n! No se actualizó stock porque el préstamo ya estaba devuelto.")
    }
    rv$refresh <- rv$refresh + 1
  })
  
  observeEvent(input$btn_rollback, {
    if (rv$in_tx) {
      dbExecute(con, "ROLLBACK;")
      rv$in_tx <- FALSE
      rv$log <- paste0(rv$log, "\n> ROLLBACK; (Cambios revertidos al estado inicial)")
      rv$refresh <- rv$refresh + 1
    } else {
      rv$log <- paste0(rv$log, "\n! No hay transacción activa para revertir.")
    }
  })
  
  observeEvent(input$btn_commit, {
    if (rv$in_tx) {
      dbExecute(con, "COMMIT;")
      rv$in_tx <- FALSE
      rv$log <- paste0(rv$log, "\n> COMMIT; (Cambios guardados permanentemente)")
      rv$refresh <- rv$refresh + 1
    } else {
      rv$log <- paste0(rv$log, "\n! No hay transacción activa para confirmar.")
    }
  })
  
  output$tx_status <- renderText({
    if (rv$in_tx) "TRANSACCIÓN ACTIVA (Pendiente de ROLLBACK o COMMIT)" else "SIN TRANSACCIÓN ACTIVA"
  })
  
  output$tabla_estado <- renderTable({
    rv$refresh
    dbGetQuery(con, "SELECT p.id_prestamo, CASE WHEN p.fecha_devolucion IS NULL THEN 'Activo' ELSE 'Devuelto' END AS estado, p.fecha_devolucion, l.titulo, l.disponibles FROM prestamos AS p JOIN libros AS l ON p.id_libro = l.id_libro WHERE p.id_prestamo = 1;")
  })
  
  output$tabla_prestamos <- renderTable({
    rv$refresh
    dbGetQuery(con, "SELECT * FROM prestamos;")
  })
  
  output$tabla_libros <- renderTable({
    rv$refresh
    dbGetQuery(con, "SELECT * FROM libros;")
  })
  
  output$sql_log <- renderText({ rv$log })
  
  onStop(function() { dbDisconnect(con) })
}

shinyApp(ui = ui, server = server)
