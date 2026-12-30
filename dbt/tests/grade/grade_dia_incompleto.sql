-- Todo dia tem as 950 células do recorte, com chuva. Um dia incompleto distorceria as médias pela área;
-- por isso a falha barra a reconstrução das tabelas.
select data, count(*) as celulas, count(chuva_mm) as com_chuva
from {{ ref('stg_merge__diario') }}
group by data
having count(*) <> 950 or count(chuva_mm) <> 950
