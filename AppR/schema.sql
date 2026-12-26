create table profiles(id uuid primary key references auth.users on delete cascade, code text unique not null, name text not null, is_admin boolean not null default false);
create table classes(id text primary key, name text not null, class_teacher text default '', locks jsonb not null, subject_teachers jsonb not null);
create table students(id text primary key, class_id text not null references classes, roll text not null, name text not null, father text, mother text, unique(class_id,roll));
create table attendance(student_id text references students, term text, present int not null, total int not null, primary key(student_id,term));
create table marks(student_id text references students, term text, subject text, value int check(value between 0 and 100), primary key(student_id,term,subject));
create table settings(id int primary key check(id=1), session text);

create function new_profile() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into profiles(id,code,name) values(new.id, upper(new.raw_user_meta_data->>'code'), new.raw_user_meta_data->>'name'); return new; end $$;
create trigger on_signup after insert on auth.users for each row execute function new_profile();

create function is_admin() returns boolean language sql stable security definer set search_path=public as $$ select coalesce((select is_admin from profiles where id=auth.uid()),false) $$;
create function my_code() returns text language sql stable security definer set search_path=public as $$ select code from profiles where id=auth.uid() $$;
create function is_ct(c text) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from classes where id=c and class_teacher=my_code()) $$;
create function teaches_in(c text) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from classes k, jsonb_each_text(k.subject_teachers) s where k.id=c and s.value=my_code()) $$;
create function class_of(s text) returns text language sql stable security definer set search_path=public as $$ select class_id from students where id=s $$;
create function teaches(s text, sub text) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from classes where id=class_of(s) and subject_teachers->>sub=my_code()) $$;
create function is_open(s text, t text) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from classes where id=class_of(s) and locks->>t='Open') $$;

alter table profiles enable row level security; alter table classes enable row level security; alter table students enable row level security;
alter table attendance enable row level security; alter table marks enable row level security; alter table settings enable row level security;
create policy r on profiles for select to authenticated using (true);
create policy r on classes for select to authenticated using (true);
create policy w on classes for all to authenticated using (is_admin()) with check (is_admin());
create policy r on settings for select to authenticated using (true);
create policy w on settings for all to authenticated using (is_admin()) with check (is_admin());
create policy r on students for select to authenticated using (is_admin() or is_ct(class_id) or teaches_in(class_id));
create policy w on students for all to authenticated using (is_ct(class_id)) with check (is_ct(class_id));
create policy r on attendance for select to authenticated using (is_admin() or is_ct(class_of(student_id)));
create policy w on attendance for all to authenticated using (is_ct(class_of(student_id)) and is_open(student_id,term)) with check (is_ct(class_of(student_id)) and is_open(student_id,term));
create policy r on marks for select to authenticated using (is_admin() or is_ct(class_of(student_id)) or teaches(student_id,subject));
create policy w on marks for all to authenticated using (teaches(student_id,subject) and is_open(student_id,term)) with check (teaches(student_id,subject) and is_open(student_id,term));
grant select on profiles to authenticated;
grant select,insert,update on classes,students,attendance,marks,settings to authenticated;
