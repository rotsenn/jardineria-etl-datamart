# Base de datos origen

`jardineria_mariadb.sql` es el script de Jardinería adaptado para MariaDB:
se cambió `identity(1,1)` por `AUTO_INCREMENT`, se agregó `NULL` en las columnas autonuméricas de los INSERT,
se reemplazaron los nombres de categoría de los productos por su identificador y se desactivaron las llaves foráneas
durante la carga, porque el script original tiene registros que apuntan a datos que no existen.
