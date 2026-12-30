-- Todo dia tem os 78 municípios, as 10 microrregiões, as 4 macrorregiões e o estado.
select data, nivel, count(*) as territorios
from {{ ref('grade_chuva_diaria_regiao') }}
group by data, nivel
having count(*) <> case nivel when 'município' then 78 when 'microrregião' then 10 when 'macrorregião' then 4 else 1 end
