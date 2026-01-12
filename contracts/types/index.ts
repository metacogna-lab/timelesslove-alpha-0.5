/**
 * Shared TypeScript contracts for the Timeless Love platform.
 * These interfaces must remain backward compatible. Add new optional fields
 * or new interfaces instead of mutating existing shapes.
 */

export type UserRole = 'ADULT' | 'TEEN' | 'CHILD' | 'GRANDPARENT' | 'PET';

export interface UserProfile {
  id: string;
  supabaseAuthId: string;
  familyUnitId: string;
  role: UserRole;
  displayName: string;
  email: string;
  avatarUrl?: string;
  timezone?: string;
  preferences?: Record<string, unknown>;
  createdAt: string;
  updatedAt: string;
}

export interface FamilyUnit {
  id: string;
  name: string;
  motto?: string;
  coverPhotoUrl?: string;
  primaryAdultId: string;
  memberIds: string[];
  createdAt: string;
  updatedAt: string;
}

export interface AuthTokens {
  accessToken: string;
  refreshToken: string;
  tokenType: 'Bearer';
  expiresIn: number;
  refreshExpiresIn: number;
}

export interface AuthenticatedUser {
  profile: UserProfile;
  tokens: AuthTokens;
}

export interface RegisterAdultRequest {
  email: string;
  password: string;
  displayName: string;
  familyName: string;
  timezone?: string;
}

export interface RegisterTeenRequest {
  inviteToken: string;
  email: string;
  password: string;
  displayName: string;
}

export interface RegisterChildRequest {
  inviteToken: string;
  displayName: string;
  birthdate: string;
}

export interface LoginRequest {
  email: string;
  password: string;
}

export interface Invite {
  id: string;
  token: string;
  invitedEmail: string;
  familyUnitId: string;
  role: Exclude<UserRole, 'ADULT'>;
  status: 'PENDING' | 'ACCEPTED' | 'EXPIRED' | 'REVOKED';
  expiresAt: string;
  createdBy: string;
  createdAt: string;
}

export type ReactionType = 'HEART' | 'HUG' | 'LAUGH' | 'TEAR' | 'WOW';

export interface Reaction {
  id: string;
  memoryId: string;
  userId: string;
  type: ReactionType;
  createdAt: string;
}

export interface ReactionSummary {
  total: number;
  breakdown: Record<ReactionType, number>;
  viewerReaction?: Reaction;
}

export interface Comment {
  id: string;
  memoryId: string;
  userId: string;
  body: string;
  parentId?: string;
  path: string[];
  createdAt: string;
  updatedAt: string;
  children?: Comment[];
}

export interface MemoryMedia {
  id: string;
  memoryId: string;
  path: string;
  mimeType: string;
  sizeBytes: number;
  width?: number;
  height?: number;
  durationSeconds?: number;
  thumbnailPath?: string;
  status: 'PENDING' | 'PROCESSING' | 'COMPLETED' | 'FAILED';
  metadata?: Record<string, unknown>;
  createdAt: string;
  updatedAt: string;
}

export interface Memory {
  id: string;
  familyUnitId: string;
  authorId: string;
  title: string;
  description?: string;
  capturedAt: string;
  tags: string[];
  visibility: 'FAMILY' | 'ADULTS' | 'PRIVATE';
  media: MemoryMedia[];
  reactions: ReactionSummary;
  commentsCount: number;
  processingStatus: 'PENDING' | 'PROCESSING' | 'COMPLETED';
  createdAt: string;
  updatedAt: string;
}

export interface StorageSignedUrlRequest {
  path: string;
  mimeType: string;
  sizeBytes: number;
  expiresInSeconds?: number;
}

export interface StorageSignedUrlResponse {
  url: string;
  path: string;
  expiresAt: string;
  method: 'GET' | 'PUT';
  headers?: Record<string, string>;
}

export interface AnalyticsEvent {
  id: string;
  name: string;
  userId: string;
  familyUnitId: string;
  payload: Record<string, unknown>;
  createdAt: string;
}

export interface PaginatedResponse<T> {
  items: T[];
  nextCursor?: string;
  prevCursor?: string;
  total?: number;
}

export interface ApiError {
  code: string;
  message: string;
  details?: Record<string, unknown>;
  status?: number;
  traceId?: string;
}

