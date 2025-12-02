ALTER SESSION SET NLS_NUMERIC_CHARACTERS = ',.'; -- Cambiar signos numericos

/* Caso 1 */
SELECT 
    p.id_profesional AS "ID",
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS "PROFESIONAL",
    SUM(CASE WHEN e.cod_sector = 3 THEN 1 ELSE 0 END) AS "NRO ASESORIA BANCA",
    TO_CHAR(SUM(CASE WHEN e.cod_sector = 3 THEN a.honorario ELSE 0 END), '$99G999G999') AS "MONTO_TOTAL_BANCA",
    SUM(CASE WHEN e.cod_sector = 4 THEN 1 ELSE 0 END) AS "NRO ASESORIA RETAIL",
    TO_CHAR(SUM(CASE WHEN e.cod_sector = 4 THEN a.honorario ELSE 0 END), '$99G999G999') AS "MONTO_TOTAL_RETAIL",
    COUNT(a.honorario) AS "TOTAL ASESORIAS",
    TO_CHAR(SUM(a.honorario), '$99G999G999') AS "TOTAL HONORARIOS"
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
JOIN empresa e ON a.cod_empresa = e.cod_empresa
WHERE e.cod_sector IN (3, 4)
AND p.id_profesional IN (
    SELECT a_b.id_profesional 
    FROM asesoria a_b 
    JOIN empresa e_b ON a_b.cod_empresa = e_b.cod_empresa 
    WHERE e_b.cod_sector = 3
    INTERSECT
    SELECT a_r.id_profesional 
    FROM asesoria a_r 
    JOIN empresa e_r ON a_r.cod_empresa = e_r.cod_empresa 
    WHERE e_r.cod_sector = 4
)
GROUP BY p.id_profesional, p.appaterno, p.apmaterno, p.nombre
ORDER BY p.id_profesional ASC;

/* Caso 2, crear reporte_mes */
CREATE TABLE REPORTE_MES AS
SELECT 
    p.id_profesional AS ID_PROF,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS NOMBRE_COMPLETO,
    pr.nombre_profesion AS NOMBRE_PROFESION,
    c.nom_comuna AS NOM_COMUNA,
    COUNT(a.honorario) AS NRO_ASESORIAS,
    ROUND(SUM(a.honorario), 0) AS MONTO_TOTAL_HONORARIOS,
    ROUND(AVG(a.honorario), 0) AS PROMEDIO_HONORARIO,
    ROUND(MIN(a.honorario), 0) AS HONORARIO_MINIMO,
    ROUND(MAX(a.honorario), 0) AS HONORARIO_MAXIMO
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
JOIN profesion pr ON p.cod_profesion = pr.cod_profesion
JOIN comuna c ON p.cod_comuna = c.cod_comuna
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 4 
  AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY 
    p.id_profesional, 
    p.appaterno, 
    p.apmaterno, 
    p.nombre, 
    pr.nombre_profesion, 
    c.nom_comuna
ORDER BY p.id_profesional ASC;

/* Informe Caso 3 antes de actualizar el sueldo*/
SELECT 
    ROUND(SUM(a.honorario), 0) AS HONORARIO,
    p.id_profesional AS ID_PROFESIONAL,
    p.numrun_prof AS NUMRUN_PROF,
    p.sueldo AS SUELDO
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 3 
  AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional ASC;

/* Caso 3, ejecutar update */
UPDATE profesional p
SET p.sueldo = ROUND(p.sueldo * (
    SELECT CASE 
        -- Si es menor a 1m, aumento del 10%
        WHEN SUM(a.honorario) < 1000000 THEN 1.10
        -- Si es mayor o igual a 1m, aumento del 15%
        ELSE 1.15 
    END
    FROM asesoria a
    WHERE a.id_profesional = p.id_profesional
    AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
    AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
    GROUP BY a.id_profesional
), 0)
WHERE EXISTS (
    -- Aseguramos que solo se actualicen los profesionales que tuvieron actividad
    SELECT 1
    FROM asesoria a
    WHERE a.id_profesional = p.id_profesional
    AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
    AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
);

/* Informe Caso 3 despues de actualizar el sueldo*/
SELECT 
    ROUND(SUM(a.honorario), 0) AS HONORARIO,
    p.id_profesional AS ID_PROFESIONAL,
    p.numrun_prof AS NUMRUN_PROF,
    p.sueldo AS SUELDO
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 3 
  AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional ASC;