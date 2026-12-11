-- Report: Distribution Set
-- DTRXI4 report_id: 612
-- Requested by Excel skills as: Distribution Set
-- Match status: Supporting report - not skill-specific

select
dsl.set_of_books_id,
dsa.creation_date,
dsa.distribution_set_name,
dsa.description dsa_description ,
dsl.description dsl_description,
--dsl.dist_code_combination_id,
glc.concatenated_segments
from
apps.ap_Distribution_set_lines_all dsl,
apps.ap_Distribution_sets_all dsa,
apps.gl_code_combinations_kfv glc
where
1=1
and dsa.distribution_set_id = dsl.distribution_set_id
and dsl.dist_code_combination_id = glc.code_combination_id
