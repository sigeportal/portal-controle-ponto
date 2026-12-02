import { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { DataStore } from '../repositories/DataStore';
import { Employee, UserRole } from '../types/models';

export interface AuthPayload {
  userId: string;
  username: string;
  role: UserRole;
}

export interface AuthenticatedRequest extends Request {
  auth?: AuthPayload;
  currentUser?: Employee;
}

export function getJwtSecret(): string {
  return process.env.JWT_SECRET || 'pontoapp-dev-secret-change-in-production';
}

export function signAuthToken(payload: AuthPayload): string {
  return jwt.sign(payload, getJwtSecret(), { expiresIn: '7d' });
}

export function sanitizeEmployee(emp: Employee) {
  const { passwordHash: _ph, faceDescriptor: _fd, ...safe } = emp;
  return safe;
}

export function createAuthMiddleware(store: DataStore) {
  const requireAuth = async (
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      const header = req.headers.authorization || '';
      const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
      if (!token) {
        res.status(401).json({ error: 'Token de autenticação não informado.' });
        return;
      }

      const decoded = jwt.verify(token, getJwtSecret()) as AuthPayload;
      const employee = await store.getEmployeeById(decoded.userId);
      if (!employee || !employee.active) {
        res.status(401).json({ error: 'Sessão inválida ou usuário inativo.' });
        return;
      }

      req.auth = decoded;
      req.currentUser = employee;
      next();
    } catch {
      res.status(401).json({ error: 'Token inválido ou expirado.' });
    }
  };

  const requireAdmin = (
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction
  ): void => {
    if (!req.currentUser || req.currentUser.role !== 'admin') {
      res.status(403).json({
        error: 'Acesso restrito a administradores.',
      });
      return;
    }
    next();
  };

  return { requireAuth, requireAdmin };
}
