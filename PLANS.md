# Materialization

The advantage of materialization is that everything is pre-rendered and immediately ready to go. The disadvantage is the sheer quantity of storage space needed.

- [ ] Materialize every thread into an html file. (There are currently 53k.)
- [ ] Materialize every post into an html file. (There are currently 1m.)
- [ ] Materialize every forum such that you can search it.

# Database-ify

But how do you read from this database?

- [ ] Push all the data into a SQLite database.
- [ ] Index by thread title.
- [ ] Index by user.
- [ ] Full text index?

# Fix Links

Only really relevant after a hosting solution has been decided, I guess.

- [ ] Links to other forum posts.
- [ ] Links to other forum threads.
- [ ] Links to forum users.

# Fix bugs

- [x] Unicode isn't getting encoded into HTML properly when looping through Ruby.
- [ ] Fix `h-hide-on-wide-column` or whatever not working; missing some kind of CSS.
- [ ] Fix not marking post-ids.
- [ ] Actually link the last post.

# Aesthetics

- [ ] Fix the breadcrumbs.
- [ ] Fix spacing between subforums and topic list.
- [ ] Subforum descriptions.

# Nice to have

- [ ] Convert datetimes on forum materialization to `time` element?
- [ ] Convert to using Ox rather than using string interp?
- [ ] Highlight post based on location.hash?
