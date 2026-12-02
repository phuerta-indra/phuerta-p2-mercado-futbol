SELECT TRY_TO_NUMBER(g.SEASON::STRING) AS temporada,
       g.COMPETITION_ID,
       COUNT(*)                         AS partidos,
       COUNT_IF(a.GAME_ID IS NULL)      AS sin_apariciones
FROM RAW.GAMES g
LEFT JOIN (SELECT DISTINCT GAME_ID FROM RAW.APPEARANCES) a
       ON g.GAME_ID = a.GAME_ID
GROUP BY 1, 2
HAVING COUNT_IF(a.GAME_ID IS NULL) > 0
ORDER BY 1 DESC, sin_apariciones DESC;

