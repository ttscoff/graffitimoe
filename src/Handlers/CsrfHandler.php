<?php

declare(strict_types=1);

namespace Graffiti\Handlers;

use Graffiti\Http\Request;
use Graffiti\Http\Response;
use Graffiti\SessionBag;

/** GET /csrf — plain-text CSRF token for API clients (session cookie required). */
final class CsrfHandler
{
    public function __construct(
        private SessionBag $session,
    ) {
    }

    public function handle(Request $request): Response
    {
        if ($request->method !== 'GET') {
            return Response::plain('Method not allowed.', 405);
        }

        return Response::plain($this->session->csrfToken())
            ->withHeader('Cache-Control', 'no-store');
    }
}
