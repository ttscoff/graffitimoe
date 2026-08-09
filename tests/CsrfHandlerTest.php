<?php

declare(strict_types=1);

namespace Graffiti\Tests;

use Graffiti\ArraySession;
use Graffiti\Handlers\CsrfHandler;
use Graffiti\Http\Request;
use PHPUnit\Framework\TestCase;

final class CsrfHandlerTest extends TestCase
{
    public function test_returns_plain_csrf_token(): void
    {
        $session = new ArraySession();
        $handler = new CsrfHandler($session);
        $res = $handler->handle(new Request('GET', '/csrf', [], [], '', [], '1.1.1.1'));
        $this->assertSame(200, $res->status);
        $token = trim($res->body);
        $this->assertNotSame('', $token);
        $this->assertSame($session->csrfToken(), $token);
        $this->assertSame('no-store', $res->headers['Cache-Control'] ?? null);
    }
}
