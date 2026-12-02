alter table public.matches
  add column if not exists games_to_win integer not null default 8
  check (games_to_win in (6, 8));

create or replace function public.validate_match_score_length()
returns trigger language plpgsql as $$
declare
  target_games integer;
  high_score integer;
  low_score integer;
begin
  select games_to_win into target_games from public.matches where id = new.match_id;
  if target_games is null then raise exception 'Match not found for score.'; end if;
  high_score := greatest(new.blue_games, new.white_games);
  low_score := least(new.blue_games, new.white_games);
  if high_score = target_games and low_score = target_games - 1 then return new; end if;
  if high_score < target_games or high_score - low_score < 2 then
    raise exception 'Invalid score for a %-game match. A team must reach at least % games and lead by 2, except the %-% tiebreak result.',
      target_games, target_games, target_games, target_games - 1;
  end if;
  return new;
end;
$$;

drop trigger if exists validate_match_score_length on public.match_scores;
create trigger validate_match_score_length
before insert or update of blue_games, white_games, match_id
on public.match_scores for each row
execute function public.validate_match_score_length();

alter table public.match_scores drop constraint if exists match_scores_check;
