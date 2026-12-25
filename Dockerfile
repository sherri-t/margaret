FROM ruby:3.2.2-slim

ENV RACK_ENV=production \
    PORT=8080 \
    LANG=C.UTF-8

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
      build-essential libpq-dev nodejs supervisor \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY Gemfile Gemfile.lock .ruby-version /app/
RUN bundle config set --local deployment true \
    && bundle config set --local without "development test" \
    && bundle install

COPY docker/supervisord.conf /etc/supervisord.conf
COPY . /app

RUN useradd -m margaret \
    && chown -R margaret:margaret /app
USER margaret

EXPOSE 8080

CMD ["/app/docker/start.sh"]
