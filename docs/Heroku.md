# margaret on Heroku

Replace the clone URL with wherever your copy of this repository lives.

```sh
git clone https://github.com/sherri-t/margaret.git
cd margaret
heroku create
heroku addons:create heroku-postgresql
git push heroku HEAD:main

heroku config:set APP_URL=`heroku apps:info --shell | grep web_url | cut -d= -f2`
heroku config:set SECRET_TOKEN=`openssl rand -hex 32`

heroku run rake db:migrate
heroku restart

heroku addons:create scheduler
heroku addons:open scheduler
```

Add an hourly task that runs `rake lazy_fetch`.

Load the app and follow the instructions to set a password and import your feeds.

Heroku no longer has a free plan, so both the dyno and the database are paid.

## Updating the app

From the app's directory:

```sh
git pull
git push heroku HEAD:main
heroku run rake db:migrate
heroku restart
```

## Password reset

To change your password, run `heroku run rake change_password` from the app folder.

## Cleaning up old stories

`heroku run rake cleanup_old_stories` deletes read, unstarred stories more than 30 days old. Run it by hand or add it to the scheduler.
