import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { DataStore } from '../repositories/DataStore';
import {
  AuthenticatedRequest,
  createAuthMiddleware,
  sanitizeEmployee,
  signAuthToken,
} from '../middleware/auth';

const loginSchema = z.object({
  username: z.string().trim().min(1, 'Informe o usuário.'),
  password: z.string().min(1, 'Informe a senha.'),
});

const adminPasswordSchema = z.object({
  password: z.string().min(1, 'Informe a senha do administrador.'),
});

export function createAuthRoutes(store: DataStore): Router {
  const router = Router();
  const { requireAuth, requireAdmin } = createAuthMiddleware(store);

  router.post('/login', async (req, res) => {
    try {
      const parsed = loginSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const { username, password } = parsed.data;
      const employee = await store.getEmployeeByUsername(username);
      if (!employee || !employee.active) {
        res.status(401).json({ error: 'Usuário ou senha inválidos.' });
        return;
      }

      const valid = await bcrypt.compare(password, employee.passwordHash);
      if (!valid) {
        res.status(401).json({ error: 'Usuário ou senha inválidos.' });
        return;
      }

      const token = signAuthToken({
        userId: employee.id,
        username: employee.username,
        role: employee.role,
      });

      res.json({
        token,
        user: sanitizeEmployee(employee),
      });
    } catch (err) {
      console.error('Login error:', err);
      res.status(500).json({ error: 'Erro interno ao autenticar.' });
    }
  });

  router.get('/me', requireAuth, async (req: AuthenticatedRequest, res) => {
    res.json({ user: sanitizeEmployee(req.currentUser!) });
  });

  router.post(
    '/verify-admin-password',
    requireAuth,
    requireAdmin,
    async (req: AuthenticatedRequest, res) => {
      try {
        const parsed = adminPasswordSchema.safeParse(req.body);
        if (!parsed.success) {
          res.status(400).json({ error: parsed.error.issues[0].message });
          return;
        }

        const valid = await bcrypt.compare(
          parsed.data.password,
          req.currentUser!.passwordHash
        );
        if (!valid) {
          res.status(401).json({ error: 'Senha de administrador incorreta.' });
          return;
        }

        res.json({ valid: true });
      } catch (err) {
        console.error('Verify admin password error:', err);
        res.status(500).json({ error: 'Erro ao verificar senha.' });
      }
    }
  );

  return router;
}
