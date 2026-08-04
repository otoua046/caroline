export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "14.15"
  }
  dashboard_api: {
    Tables: {
      [_ in never]: never
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      accept_invitation: { Args: { p_invitation_token: string }; Returns: Json }
      accept_invitation_by_id: { Args: { p_invitation_id: string }; Returns: Json }
      authorize_chat_context: {
        Args: { p_document_id?: string; p_matter_id?: string; p_organization_id?: string }
        Returns: Json
      }
      can_access_document: { Args: { p_document_id: string }; Returns: boolean }
      create_client: {
        Args: {
          p_display_name: string
          p_organization_id: string
          p_primary_email?: string
        }
        Returns: string
      }
      create_deadline: {
        Args: { p_due_at: string; p_matter_id: string; p_title: string }
        Returns: string
      }
      create_matter: {
        Args: {
          p_client_id: string
          p_matter_type_id?: string
          p_reference_number: string
          p_title: string
        }
        Returns: string
      }
      create_note: {
        Args: { p_body: string; p_matter_id: string; p_visibility?: string }
        Returns: string
      }
      create_task: {
        Args: {
          p_assigned_actor_id?: string
          p_blocker?: string
          p_due_at?: string
          p_matter_id: string
          p_priority?: string
          p_title: string
        }
        Returns: string
      }
      finalize_document_upload: {
        Args: { p_document_id: string }
        Returns: Json
      }
      get_access_management_catalog: { Args: never; Returns: Json }
      get_audit_timeline: { Args: { p_matter_id?: string }; Returns: Json }
      get_client_workspace: { Args: { p_client_id: string }; Returns: Json }
      get_dashboard_summary: { Args: never; Returns: Json }
      get_deleted_documents: { Args: never; Returns: Json }
      get_document_download_manifest: {
        Args: { p_document_id: string }
        Returns: Json
      }
      get_document_readiness: { Args: { p_matter_id?: string }; Returns: Json }
      get_matter_workspace: { Args: { p_matter_id: string }; Returns: Json }
      get_open_tasks: { Args: never; Returns: Json }
      get_recent_caroline_actions: { Args: never; Returns: Json }
      get_upcoming_deadlines: { Args: never; Returns: Json }
      get_user_clients: { Args: never; Returns: Json }
      get_user_consultations: { Args: never; Returns: Json }
      get_user_documents: { Args: never; Returns: Json }
      get_user_matters: { Args: never; Returns: Json }
      get_user_organizations: { Args: never; Returns: Json }
      get_users_and_access: { Args: never; Returns: Json }
      map_dashboard_session: {
        Args: {
          p_client_session_id: string
          p_matter_id?: string
          p_organization_id?: string
        }
        Returns: string
      }
      mark_invitation_delivery_failed: {
        Args: { p_invitation_id: string }
        Returns: undefined
      }
      prepare_invitation: {
        Args: {
          p_email: string
          p_expires_at: string
          p_invitation_token: string
          p_organization_id: string
          p_role_slug: string
        }
        Returns: Json
      }
      record_server_agent_action: {
        Args: {
          p_action_type: string
          p_actor_auth_user_id: string
          p_dashboard_session_id: string
          p_idempotency_key?: string
          p_matter_id?: string
          p_origin?: string
          p_result_metadata?: Json
          p_status: string
        }
        Returns: string
      }
      register_document: {
        Args: {
          p_bucket: string
          p_byte_size?: number
          p_checksum?: string
          p_confidentiality?: string
          p_document_type: string
          p_filename: string
          p_matter_id: string
          p_mime_type?: string
          p_requirement_id?: string
          p_title: string
        }
        Returns: Json
      }
      restore_document: { Args: { p_document_id: string }; Returns: undefined }
      revoke_client_access: {
        Args: { p_actor_id: string; p_client_id: string }
        Returns: undefined
      }
      revoke_matter_access: {
        Args: { p_actor_id: string; p_matter_id: string }
        Returns: undefined
      }
      set_client_access: {
        Args: {
          p_access_level: string
          p_actor_id: string
          p_client_id: string
          p_expires_at?: string
        }
        Returns: undefined
      }
      set_matter_access: {
        Args: {
          p_access_level: string
          p_actor_id: string
          p_expires_at?: string
          p_matter_id: string
        }
        Returns: undefined
      }
      soft_delete_document: {
        Args: { p_document_id: string }
        Returns: undefined
      }
      update_membership: {
        Args: { p_membership_id: string; p_role_slug: string; p_status: string }
        Returns: undefined
      }
      update_current_actor_profile: {
        Args: { p_display_name: string }
        Returns: undefined
      }
      update_task_status: {
        Args: { p_blocker?: string; p_status: string; p_task_id: string }
        Returns: undefined
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
  legal_ops: {
    Tables: {
      actors: {
        Row: {
          auth_user_id: string
          created_at: string
          deleted_at: string | null
          display_name: string | null
          email: string | null
          id: string
          status: string
          updated_at: string
        }
        Insert: {
          auth_user_id: string
          created_at?: string
          deleted_at?: string | null
          display_name?: string | null
          email?: string | null
          id?: string
          status?: string
          updated_at?: string
        }
        Update: {
          auth_user_id?: string
          created_at?: string
          deleted_at?: string | null
          display_name?: string | null
          email?: string | null
          id?: string
          status?: string
          updated_at?: string
        }
        Relationships: []
      }
      agent_actions: {
        Row: {
          action_type: string
          actor_id: string
          completed_at: string | null
          created_at: string
          dashboard_session_id: string | null
          id: string
          idempotency_key: string | null
          matter_id: string | null
          organization_id: string
          origin: string
          request_metadata: Json
          result_metadata: Json
          status: string
        }
        Insert: {
          action_type: string
          actor_id: string
          completed_at?: string | null
          created_at?: string
          dashboard_session_id?: string | null
          id?: string
          idempotency_key?: string | null
          matter_id?: string | null
          organization_id: string
          origin?: string
          request_metadata?: Json
          result_metadata?: Json
          status: string
        }
        Update: {
          action_type?: string
          actor_id?: string
          completed_at?: string | null
          created_at?: string
          dashboard_session_id?: string | null
          id?: string
          idempotency_key?: string | null
          matter_id?: string | null
          organization_id?: string
          origin?: string
          request_metadata?: Json
          result_metadata?: Json
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "agent_actions_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "agent_actions_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "agent_actions_dashboard_session_id_fkey"
            columns: ["dashboard_session_id"]
            isOneToOne: false
            referencedRelation: "dashboard_sessions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "agent_actions_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "agent_actions_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "agent_actions_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "agent_actions_session_organization_fk"
            columns: ["dashboard_session_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "dashboard_sessions"
            referencedColumns: ["id", "organization_id"]
          },
        ]
      }
      audit_events: {
        Row: {
          actor_id: string | null
          created_at: string
          entity_id: string | null
          entity_type: string
          event_type: string
          id: string
          matter_id: string | null
          occurred_at: string
          organization_id: string
          provenance: Json
        }
        Insert: {
          actor_id?: string | null
          created_at?: string
          entity_id?: string | null
          entity_type: string
          event_type: string
          id?: string
          matter_id?: string | null
          occurred_at?: string
          organization_id: string
          provenance?: Json
        }
        Update: {
          actor_id?: string | null
          created_at?: string
          entity_id?: string | null
          entity_type?: string
          event_type?: string
          id?: string
          matter_id?: string | null
          occurred_at?: string
          organization_id?: string
          provenance?: Json
        }
        Relationships: [
          {
            foreignKeyName: "audit_events_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "audit_events_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "audit_events_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "audit_events_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "audit_events_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      automation_runs: {
        Row: {
          automation_name: string
          created_at: string
          finished_at: string | null
          id: string
          idempotency_key: string | null
          matter_id: string | null
          organization_id: string
          started_at: string | null
          status: string
          triggered_by_actor_id: string | null
        }
        Insert: {
          automation_name: string
          created_at?: string
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          matter_id?: string | null
          organization_id: string
          started_at?: string | null
          status: string
          triggered_by_actor_id?: string | null
        }
        Update: {
          automation_name?: string
          created_at?: string
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          matter_id?: string | null
          organization_id?: string
          started_at?: string | null
          status?: string
          triggered_by_actor_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "automation_runs_actor_organization_fk"
            columns: ["triggered_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "automation_runs_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "automation_runs_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "automation_runs_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "automation_runs_triggered_by_actor_id_fkey"
            columns: ["triggered_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
        ]
      }
      client_access: {
        Row: {
          access_level: string
          actor_id: string
          client_id: string
          created_at: string
          expires_at: string | null
          granted_by_actor_id: string | null
          id: string
          organization_id: string
        }
        Insert: {
          access_level?: string
          actor_id: string
          client_id: string
          created_at?: string
          expires_at?: string | null
          granted_by_actor_id?: string | null
          id?: string
          organization_id: string
        }
        Update: {
          access_level?: string
          actor_id?: string
          client_id?: string
          created_at?: string
          expires_at?: string | null
          granted_by_actor_id?: string | null
          id?: string
          organization_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "client_access_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "client_access_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "client_access_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "client_access_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "client_access_granted_by_actor_id_fkey"
            columns: ["granted_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "client_access_granted_by_organization_fk"
            columns: ["granted_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "client_access_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      clients: {
        Row: {
          created_at: string
          created_by_actor_id: string | null
          deleted_at: string | null
          display_name: string
          external_id: string | null
          id: string
          organization_id: string
          source: string
          status: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          display_name: string
          external_id?: string | null
          id?: string
          organization_id: string
          source?: string
          status?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          display_name?: string
          external_id?: string | null
          id?: string
          organization_id?: string
          source?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "clients_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "clients_created_by_membership_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "clients_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      consultations: {
        Row: {
          assigned_actor_id: string | null
          client_id: string
          created_at: string
          created_by_actor_id: string | null
          external_id: string | null
          id: string
          matter_id: string | null
          organization_id: string
          scheduled_for: string | null
          source: string
          status: string
          updated_at: string
        }
        Insert: {
          assigned_actor_id?: string | null
          client_id: string
          created_at?: string
          created_by_actor_id?: string | null
          external_id?: string | null
          id?: string
          matter_id?: string | null
          organization_id: string
          scheduled_for?: string | null
          source?: string
          status?: string
          updated_at?: string
        }
        Update: {
          assigned_actor_id?: string | null
          client_id?: string
          created_at?: string
          created_by_actor_id?: string | null
          external_id?: string | null
          id?: string
          matter_id?: string | null
          organization_id?: string
          scheduled_for?: string | null
          source?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "consultations_assigned_actor_id_fkey"
            columns: ["assigned_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "consultations_assigned_organization_fk"
            columns: ["assigned_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "consultations_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "consultations_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "consultations_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "consultations_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "consultations_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "consultations_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "consultations_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      contacts: {
        Row: {
          client_id: string
          created_at: string
          created_by_actor_id: string | null
          deleted_at: string | null
          email: string | null
          external_id: string | null
          full_name: string
          id: string
          organization_id: string
          phone: string | null
          relationship: string
          source: string
          updated_at: string
        }
        Insert: {
          client_id: string
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          email?: string | null
          external_id?: string | null
          full_name: string
          id?: string
          organization_id: string
          phone?: string | null
          relationship?: string
          source?: string
          updated_at?: string
        }
        Update: {
          client_id?: string
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          email?: string | null
          external_id?: string | null
          full_name?: string
          id?: string
          organization_id?: string
          phone?: string | null
          relationship?: string
          source?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "contacts_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "contacts_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "contacts_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "contacts_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "contacts_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      dashboard_sessions: {
        Row: {
          actor_id: string
          client_session_id: string
          created_at: string
          expires_at: string | null
          hermes_context_key: string
          id: string
          last_seen_at: string
          matter_id: string | null
          organization_id: string
          status: string
        }
        Insert: {
          actor_id: string
          client_session_id: string
          created_at?: string
          expires_at?: string | null
          hermes_context_key?: string
          id?: string
          last_seen_at?: string
          matter_id?: string | null
          organization_id: string
          status?: string
        }
        Update: {
          actor_id?: string
          client_session_id?: string
          created_at?: string
          expires_at?: string | null
          hermes_context_key?: string
          id?: string
          last_seen_at?: string
          matter_id?: string | null
          organization_id?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "dashboard_sessions_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "dashboard_sessions_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "dashboard_sessions_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "dashboard_sessions_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "dashboard_sessions_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      deadlines: {
        Row: {
          client_id: string | null
          created_at: string
          created_by_actor_id: string | null
          due_at: string
          external_id: string | null
          id: string
          matter_id: string | null
          organization_id: string
          source: string
          status: string
          title: string
          updated_at: string
        }
        Insert: {
          client_id?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          due_at: string
          external_id?: string | null
          id?: string
          matter_id?: string | null
          organization_id: string
          source?: string
          status?: string
          title: string
          updated_at?: string
        }
        Update: {
          client_id?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          due_at?: string
          external_id?: string | null
          id?: string
          matter_id?: string | null
          organization_id?: string
          source?: string
          status?: string
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "deadlines_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "deadlines_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "deadlines_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "deadlines_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "deadlines_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "deadlines_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "deadlines_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      document_checklists: {
        Row: {
          created_at: string
          created_by_actor_id: string | null
          id: string
          matter_id: string
          name: string
          organization_id: string
          status: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by_actor_id?: string | null
          id?: string
          matter_id: string
          name: string
          organization_id: string
          status?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by_actor_id?: string | null
          id?: string
          matter_id?: string
          name?: string
          organization_id?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "document_checklists_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_checklists_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "document_checklists_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_checklists_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "document_checklists_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      document_links: {
        Row: {
          client_id: string | null
          created_at: string
          document_id: string
          id: string
          link_type: string
          matter_id: string | null
          organization_id: string
        }
        Insert: {
          client_id?: string | null
          created_at?: string
          document_id: string
          id?: string
          link_type?: string
          matter_id?: string | null
          organization_id: string
        }
        Update: {
          client_id?: string | null
          created_at?: string
          document_id?: string
          id?: string
          link_type?: string
          matter_id?: string | null
          organization_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "document_links_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_links_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "document_links_document_id_fkey"
            columns: ["document_id"]
            isOneToOne: false
            referencedRelation: "documents"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_links_document_organization_fk"
            columns: ["document_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "documents"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "document_links_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_links_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "document_links_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      document_requirements: {
        Row: {
          created_at: string
          document_type: string
          due_at: string | null
          id: string
          matter_id: string
          organization_id: string
          required: boolean
          status: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          document_type: string
          due_at?: string | null
          id?: string
          matter_id: string
          organization_id: string
          required?: boolean
          status?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          document_type?: string
          due_at?: string | null
          id?: string
          matter_id?: string
          organization_id?: string
          required?: boolean
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "document_requirements_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_requirements_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "document_requirements_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      document_versions: {
        Row: {
          byte_size: number | null
          checksum: string | null
          created_at: string
          created_by_actor_id: string | null
          document_id: string
          id: string
          mime_type: string | null
          organization_id: string
          original_filename: string
          storage_bucket: string
          storage_path: string
          version_number: number
        }
        Insert: {
          byte_size?: number | null
          checksum?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          document_id: string
          id?: string
          mime_type?: string | null
          organization_id: string
          original_filename: string
          storage_bucket: string
          storage_path: string
          version_number: number
        }
        Update: {
          byte_size?: number | null
          checksum?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          document_id?: string
          id?: string
          mime_type?: string | null
          organization_id?: string
          original_filename?: string
          storage_bucket?: string
          storage_path?: string
          version_number?: number
        }
        Relationships: [
          {
            foreignKeyName: "document_versions_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_versions_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "document_versions_document_id_fkey"
            columns: ["document_id"]
            isOneToOne: false
            referencedRelation: "documents"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "document_versions_document_organization_fk"
            columns: ["document_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "documents"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "document_versions_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      documents: {
        Row: {
          byte_size: number | null
          checksum: string | null
          client_id: string
          confidentiality: string
          created_at: string
          created_by_actor_id: string | null
          current_version_id: string | null
          deleted_at: string | null
          document_requirement_id: string | null
          document_type: string
          external_id: string | null
          id: string
          matter_id: string
          mime_type: string | null
          organization_id: string
          original_filename: string
          received_at: string | null
          source: string
          status: string
          storage_bucket: string
          storage_path: string
          title: string
          updated_at: string
          uploaded_by_actor_id: string | null
        }
        Insert: {
          byte_size?: number | null
          checksum?: string | null
          client_id: string
          confidentiality?: string
          created_at?: string
          created_by_actor_id?: string | null
          current_version_id?: string | null
          deleted_at?: string | null
          document_requirement_id?: string | null
          document_type: string
          external_id?: string | null
          id?: string
          matter_id: string
          mime_type?: string | null
          organization_id: string
          original_filename: string
          received_at?: string | null
          source?: string
          status?: string
          storage_bucket: string
          storage_path: string
          title: string
          updated_at?: string
          uploaded_by_actor_id?: string | null
        }
        Update: {
          byte_size?: number | null
          checksum?: string | null
          client_id?: string
          confidentiality?: string
          created_at?: string
          created_by_actor_id?: string | null
          current_version_id?: string | null
          deleted_at?: string | null
          document_requirement_id?: string | null
          document_type?: string
          external_id?: string | null
          id?: string
          matter_id?: string
          mime_type?: string | null
          organization_id?: string
          original_filename?: string
          received_at?: string | null
          source?: string
          status?: string
          storage_bucket?: string
          storage_path?: string
          title?: string
          updated_at?: string
          uploaded_by_actor_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "documents_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "documents_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "documents_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "documents_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "documents_current_version_id_fkey"
            columns: ["current_version_id"]
            isOneToOne: false
            referencedRelation: "document_versions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "documents_current_version_organization_document_fk"
            columns: ["current_version_id", "organization_id", "id"]
            isOneToOne: false
            referencedRelation: "document_versions"
            referencedColumns: ["id", "organization_id", "document_id"]
          },
          {
            foreignKeyName: "documents_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "documents_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "documents_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "documents_requirement_organization_matter_fk"
            columns: ["document_requirement_id", "organization_id", "matter_id"]
            isOneToOne: false
            referencedRelation: "document_requirements"
            referencedColumns: ["id", "organization_id", "matter_id"]
          },
          {
            foreignKeyName: "documents_uploaded_by_actor_id_fkey"
            columns: ["uploaded_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "documents_uploaded_by_organization_fk"
            columns: ["uploaded_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
        ]
      }
      external_identifiers: {
        Row: {
          created_at: string
          entity_id: string
          entity_type: string
          external_id: string
          id: string
          integration_connection_id: string | null
          organization_id: string
          provider: string
          source: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          entity_id: string
          entity_type: string
          external_id: string
          id?: string
          integration_connection_id?: string | null
          organization_id: string
          provider: string
          source?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          entity_id?: string
          entity_type?: string
          external_id?: string
          id?: string
          integration_connection_id?: string | null
          organization_id?: string
          provider?: string
          source?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "external_identifiers_connection_organization_fk"
            columns: ["integration_connection_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "external_identifiers_integration_connection_id_fkey"
            columns: ["integration_connection_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "external_identifiers_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      integration_connections: {
        Row: {
          config: Json
          connection_name: string
          created_at: string
          created_by_actor_id: string | null
          credential_reference: string | null
          id: string
          organization_id: string
          provider: string
          status: string
          updated_at: string
        }
        Insert: {
          config?: Json
          connection_name: string
          created_at?: string
          created_by_actor_id?: string | null
          credential_reference?: string | null
          id?: string
          organization_id: string
          provider: string
          status?: string
          updated_at?: string
        }
        Update: {
          config?: Json
          connection_name?: string
          created_at?: string
          created_by_actor_id?: string | null
          credential_reference?: string | null
          id?: string
          organization_id?: string
          provider?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "integration_connections_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "integration_connections_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "integration_connections_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      integration_health_events: {
        Row: {
          created_at: string
          detail: string | null
          id: string
          integration_connection_id: string
          occurred_at: string
          organization_id: string
          status: string
        }
        Insert: {
          created_at?: string
          detail?: string | null
          id?: string
          integration_connection_id: string
          occurred_at?: string
          organization_id: string
          status: string
        }
        Update: {
          created_at?: string
          detail?: string | null
          id?: string
          integration_connection_id?: string
          occurred_at?: string
          organization_id?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "integration_health_connection_organization_fk"
            columns: ["integration_connection_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "integration_health_events_integration_connection_id_fkey"
            columns: ["integration_connection_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "integration_health_events_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      invitations: {
        Row: {
          accepted_at: string | null
          created_at: string
          email: string
          expires_at: string
          id: string
          invitation_token_hash: string
          invited_by_actor_id: string | null
          organization_id: string
          role_id: string
          status: string
        }
        Insert: {
          accepted_at?: string | null
          created_at?: string
          email: string
          expires_at: string
          id?: string
          invitation_token_hash: string
          invited_by_actor_id?: string | null
          organization_id: string
          role_id: string
          status?: string
        }
        Update: {
          accepted_at?: string | null
          created_at?: string
          email?: string
          expires_at?: string
          id?: string
          invitation_token_hash?: string
          invited_by_actor_id?: string | null
          organization_id?: string
          role_id?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "invitations_invited_by_actor_id_fkey"
            columns: ["invited_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "invitations_inviter_organization_fk"
            columns: ["invited_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "invitations_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "invitations_role_id_fkey"
            columns: ["role_id"]
            isOneToOne: false
            referencedRelation: "roles"
            referencedColumns: ["id"]
          },
        ]
      }
      matter_access: {
        Row: {
          access_level: string
          actor_id: string
          created_at: string
          expires_at: string | null
          granted_by_actor_id: string | null
          id: string
          matter_id: string
          organization_id: string
        }
        Insert: {
          access_level?: string
          actor_id: string
          created_at?: string
          expires_at?: string | null
          granted_by_actor_id?: string | null
          id?: string
          matter_id: string
          organization_id: string
        }
        Update: {
          access_level?: string
          actor_id?: string
          created_at?: string
          expires_at?: string | null
          granted_by_actor_id?: string | null
          id?: string
          matter_id?: string
          organization_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "matter_access_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_access_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "matter_access_granted_by_actor_id_fkey"
            columns: ["granted_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_access_granted_by_organization_fk"
            columns: ["granted_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "matter_access_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_access_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "matter_access_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      matter_parties: {
        Row: {
          contact_id: string | null
          created_at: string
          created_by_actor_id: string | null
          id: string
          matter_id: string
          organization_id: string
          party_name: string | null
          party_role: string
        }
        Insert: {
          contact_id?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          id?: string
          matter_id: string
          organization_id: string
          party_name?: string | null
          party_role: string
        }
        Update: {
          contact_id?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          id?: string
          matter_id?: string
          organization_id?: string
          party_name?: string | null
          party_role?: string
        }
        Relationships: [
          {
            foreignKeyName: "matter_parties_contact_id_fkey"
            columns: ["contact_id"]
            isOneToOne: false
            referencedRelation: "contacts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_parties_contact_organization_fk"
            columns: ["contact_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "contacts"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "matter_parties_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_parties_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "matter_parties_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_parties_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "matter_parties_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      matter_status_history: {
        Row: {
          changed_by_actor_id: string | null
          created_at: string
          from_status: string | null
          id: string
          matter_id: string
          organization_id: string
          source: string
          to_status: string
        }
        Insert: {
          changed_by_actor_id?: string | null
          created_at?: string
          from_status?: string | null
          id?: string
          matter_id: string
          organization_id: string
          source?: string
          to_status: string
        }
        Update: {
          changed_by_actor_id?: string | null
          created_at?: string
          from_status?: string | null
          id?: string
          matter_id?: string
          organization_id?: string
          source?: string
          to_status?: string
        }
        Relationships: [
          {
            foreignKeyName: "matter_status_history_changed_by_actor_id_fkey"
            columns: ["changed_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_status_history_changed_by_organization_fk"
            columns: ["changed_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "matter_status_history_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matter_status_history_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "matter_status_history_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      matter_types: {
        Row: {
          active: boolean
          created_at: string
          id: string
          name: string
          organization_id: string | null
          slug: string
        }
        Insert: {
          active?: boolean
          created_at?: string
          id?: string
          name: string
          organization_id?: string | null
          slug: string
        }
        Update: {
          active?: boolean
          created_at?: string
          id?: string
          name?: string
          organization_id?: string | null
          slug?: string
        }
        Relationships: [
          {
            foreignKeyName: "matter_types_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      matters: {
        Row: {
          client_id: string
          closed_at: string | null
          created_at: string
          created_by_actor_id: string | null
          deleted_at: string | null
          external_id: string | null
          id: string
          matter_type_id: string | null
          opened_at: string
          organization_id: string
          reference_number: string
          source: string
          status: string
          title: string
          updated_at: string
        }
        Insert: {
          client_id: string
          closed_at?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          external_id?: string | null
          id?: string
          matter_type_id?: string | null
          opened_at?: string
          organization_id: string
          reference_number: string
          source?: string
          status?: string
          title: string
          updated_at?: string
        }
        Update: {
          client_id?: string
          closed_at?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          external_id?: string | null
          id?: string
          matter_type_id?: string | null
          opened_at?: string
          organization_id?: string
          reference_number?: string
          source?: string
          status?: string
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "matters_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matters_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "matters_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matters_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "matters_matter_type_id_fkey"
            columns: ["matter_type_id"]
            isOneToOne: false
            referencedRelation: "matter_types"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "matters_matter_type_organization_fk"
            columns: ["matter_type_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matter_types"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "matters_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      notes: {
        Row: {
          body: string
          client_id: string | null
          created_at: string
          created_by_actor_id: string | null
          deleted_at: string | null
          id: string
          matter_id: string | null
          organization_id: string
          updated_at: string
          visibility: string
        }
        Insert: {
          body: string
          client_id?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          id?: string
          matter_id?: string | null
          organization_id: string
          updated_at?: string
          visibility?: string
        }
        Update: {
          body?: string
          client_id?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          id?: string
          matter_id?: string | null
          organization_id?: string
          updated_at?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "notes_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notes_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "notes_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notes_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "notes_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notes_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "notes_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      organization_memberships: {
        Row: {
          actor_id: string
          created_at: string
          id: string
          invited_by_actor_id: string | null
          organization_id: string
          revoked_at: string | null
          role_id: string
          status: string
          updated_at: string
        }
        Insert: {
          actor_id: string
          created_at?: string
          id?: string
          invited_by_actor_id?: string | null
          organization_id: string
          revoked_at?: string | null
          role_id: string
          status?: string
          updated_at?: string
        }
        Update: {
          actor_id?: string
          created_at?: string
          id?: string
          invited_by_actor_id?: string | null
          organization_id?: string
          revoked_at?: string | null
          role_id?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "organization_memberships_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "organization_memberships_invited_by_actor_id_fkey"
            columns: ["invited_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "organization_memberships_inviter_organization_fk"
            columns: ["invited_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "organization_memberships_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "organization_memberships_role_id_fkey"
            columns: ["role_id"]
            isOneToOne: false
            referencedRelation: "roles"
            referencedColumns: ["id"]
          },
        ]
      }
      organizations: {
        Row: {
          created_at: string
          deleted_at: string | null
          id: string
          name: string
          slug: string
          status: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          deleted_at?: string | null
          id?: string
          name: string
          slug: string
          status?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          deleted_at?: string | null
          id?: string
          name?: string
          slug?: string
          status?: string
          updated_at?: string
        }
        Relationships: []
      }
      permissions: {
        Row: {
          created_at: string
          description: string
          id: string
          slug: string
        }
        Insert: {
          created_at?: string
          description: string
          id?: string
          slug: string
        }
        Update: {
          created_at?: string
          description?: string
          id?: string
          slug?: string
        }
        Relationships: []
      }
      role_permissions: {
        Row: {
          created_at: string
          permission_id: string
          role_id: string
        }
        Insert: {
          created_at?: string
          permission_id: string
          role_id: string
        }
        Update: {
          created_at?: string
          permission_id?: string
          role_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "role_permissions_permission_id_fkey"
            columns: ["permission_id"]
            isOneToOne: false
            referencedRelation: "permissions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "role_permissions_role_id_fkey"
            columns: ["role_id"]
            isOneToOne: false
            referencedRelation: "roles"
            referencedColumns: ["id"]
          },
        ]
      }
      roles: {
        Row: {
          created_at: string
          id: string
          is_client_role: boolean
          name: string
          slug: string
        }
        Insert: {
          created_at?: string
          id?: string
          is_client_role?: boolean
          name: string
          slug: string
        }
        Update: {
          created_at?: string
          id?: string
          is_client_role?: boolean
          name?: string
          slug?: string
        }
        Relationships: []
      }
      sync_cursors: {
        Row: {
          adapter_name: string
          created_at: string
          cursor: Json
          direction: string
          id: string
          integration_connection_id: string | null
          organization_id: string
          updated_at: string
        }
        Insert: {
          adapter_name: string
          created_at?: string
          cursor?: Json
          direction: string
          id?: string
          integration_connection_id?: string | null
          organization_id: string
          updated_at?: string
        }
        Update: {
          adapter_name?: string
          created_at?: string
          cursor?: Json
          direction?: string
          id?: string
          integration_connection_id?: string | null
          organization_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "sync_cursors_connection_organization_fk"
            columns: ["integration_connection_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "sync_cursors_integration_connection_id_fkey"
            columns: ["integration_connection_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sync_cursors_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      sync_runs: {
        Row: {
          adapter_name: string
          created_at: string
          cursor: Json
          direction: string
          finished_at: string | null
          id: string
          idempotency_key: string | null
          integration_connection_id: string | null
          organization_id: string
          started_at: string | null
          status: string
        }
        Insert: {
          adapter_name: string
          created_at?: string
          cursor?: Json
          direction: string
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          integration_connection_id?: string | null
          organization_id: string
          started_at?: string | null
          status: string
        }
        Update: {
          adapter_name?: string
          created_at?: string
          cursor?: Json
          direction?: string
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          integration_connection_id?: string | null
          organization_id?: string
          started_at?: string | null
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "sync_runs_connection_organization_fk"
            columns: ["integration_connection_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "sync_runs_integration_connection_id_fkey"
            columns: ["integration_connection_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sync_runs_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      task_dependencies: {
        Row: {
          created_at: string
          depends_on_task_id: string
          id: string
          organization_id: string
          task_id: string
        }
        Insert: {
          created_at?: string
          depends_on_task_id: string
          id?: string
          organization_id: string
          task_id: string
        }
        Update: {
          created_at?: string
          depends_on_task_id?: string
          id?: string
          organization_id?: string
          task_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "task_dependencies_depends_on_task_id_fkey"
            columns: ["depends_on_task_id"]
            isOneToOne: false
            referencedRelation: "tasks"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "task_dependencies_depends_organization_fk"
            columns: ["depends_on_task_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "tasks"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "task_dependencies_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "task_dependencies_task_id_fkey"
            columns: ["task_id"]
            isOneToOne: false
            referencedRelation: "tasks"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "task_dependencies_task_organization_fk"
            columns: ["task_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "tasks"
            referencedColumns: ["id", "organization_id"]
          },
        ]
      }
      tasks: {
        Row: {
          assigned_actor_id: string | null
          blocker: string | null
          client_id: string | null
          completed_at: string | null
          created_at: string
          created_by_actor_id: string | null
          deleted_at: string | null
          description: string | null
          due_at: string | null
          id: string
          matter_id: string | null
          organization_id: string
          priority: string
          status: string
          title: string
          updated_at: string
        }
        Insert: {
          assigned_actor_id?: string | null
          blocker?: string | null
          client_id?: string | null
          completed_at?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          description?: string | null
          due_at?: string | null
          id?: string
          matter_id?: string | null
          organization_id: string
          priority?: string
          status?: string
          title: string
          updated_at?: string
        }
        Update: {
          assigned_actor_id?: string | null
          blocker?: string | null
          client_id?: string | null
          completed_at?: string | null
          created_at?: string
          created_by_actor_id?: string | null
          deleted_at?: string | null
          description?: string | null
          due_at?: string | null
          id?: string
          matter_id?: string | null
          organization_id?: string
          priority?: string
          status?: string
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "tasks_assigned_actor_id_fkey"
            columns: ["assigned_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tasks_assigned_organization_fk"
            columns: ["assigned_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "tasks_client_id_fkey"
            columns: ["client_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tasks_client_organization_fk"
            columns: ["client_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "clients"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "tasks_created_by_actor_id_fkey"
            columns: ["created_by_actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tasks_created_by_organization_fk"
            columns: ["created_by_actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "tasks_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tasks_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "tasks_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      tool_runs: {
        Row: {
          actor_id: string | null
          agent_action_id: string | null
          created_at: string
          finished_at: string | null
          id: string
          idempotency_key: string | null
          matter_id: string | null
          organization_id: string
          started_at: string
          status: string
          tool_name: string
        }
        Insert: {
          actor_id?: string | null
          agent_action_id?: string | null
          created_at?: string
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          matter_id?: string | null
          organization_id: string
          started_at?: string
          status: string
          tool_name: string
        }
        Update: {
          actor_id?: string | null
          agent_action_id?: string | null
          created_at?: string
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          matter_id?: string | null
          organization_id?: string
          started_at?: string
          status?: string
          tool_name?: string
        }
        Relationships: [
          {
            foreignKeyName: "tool_runs_action_organization_fk"
            columns: ["agent_action_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "agent_actions"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "tool_runs_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tool_runs_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "tool_runs_agent_action_id_fkey"
            columns: ["agent_action_id"]
            isOneToOne: false
            referencedRelation: "agent_actions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tool_runs_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tool_runs_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "tool_runs_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      webhook_events: {
        Row: {
          created_at: string
          event_type: string
          external_event_id: string | null
          id: string
          idempotency_key: string | null
          integration_connection_id: string | null
          organization_id: string
          payload_metadata: Json
          processed_at: string | null
          provider: string
          received_at: string
          status: string
        }
        Insert: {
          created_at?: string
          event_type: string
          external_event_id?: string | null
          id?: string
          idempotency_key?: string | null
          integration_connection_id?: string | null
          organization_id: string
          payload_metadata?: Json
          processed_at?: string | null
          provider: string
          received_at?: string
          status?: string
        }
        Update: {
          created_at?: string
          event_type?: string
          external_event_id?: string | null
          id?: string
          idempotency_key?: string | null
          integration_connection_id?: string | null
          organization_id?: string
          payload_metadata?: Json
          processed_at?: string | null
          provider?: string
          received_at?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "webhook_events_connection_organization_fk"
            columns: ["integration_connection_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "webhook_events_integration_connection_id_fkey"
            columns: ["integration_connection_id"]
            isOneToOne: false
            referencedRelation: "integration_connections"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "webhook_events_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      work_events: {
        Row: {
          actor_id: string | null
          created_at: string
          event_type: string
          id: string
          matter_id: string | null
          occurred_at: string
          organization_id: string
          provenance: Json
          source: string
        }
        Insert: {
          actor_id?: string | null
          created_at?: string
          event_type: string
          id?: string
          matter_id?: string | null
          occurred_at?: string
          organization_id: string
          provenance?: Json
          source?: string
        }
        Update: {
          actor_id?: string | null
          created_at?: string
          event_type?: string
          id?: string
          matter_id?: string | null
          occurred_at?: string
          organization_id?: string
          provenance?: Json
          source?: string
        }
        Relationships: [
          {
            foreignKeyName: "work_events_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "actors"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "work_events_actor_organization_fk"
            columns: ["actor_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "organization_memberships"
            referencedColumns: ["actor_id", "organization_id"]
          },
          {
            foreignKeyName: "work_events_matter_id_fkey"
            columns: ["matter_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "work_events_matter_organization_fk"
            columns: ["matter_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "matters"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "work_events_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      accept_invitation_for_current_user: {
        Args: { p_invitation_token: string }
        Returns: Json
      }
      accept_invitation_for_current_user_by_id: {
        Args: { p_invitation_id: string }
        Returns: Json
      }
      access_managed_record_organization: {
        Args: { p_record_id: string; p_record_type: string }
        Returns: string
      }
      assert_org_permission: {
        Args: { p_organization_id: string; p_permission_slug: string }
        Returns: undefined
      }
      bootstrap_initial_owner: {
        Args: { p_auth_user_id: string; p_organization_slug: string }
        Returns: string
      }
      can_access_client: { Args: { p_client_id: string }; Returns: boolean }
      can_access_matter: { Args: { p_matter_id: string }; Returns: boolean }
      can_access_org: { Args: { p_organization_id: string }; Returns: boolean }
      can_read_shared_matter_staff: {
        Args: { p_actor_id: string; p_organization_id: string }
        Returns: boolean
      }
      can_write_matter: { Args: { p_matter_id: string }; Returns: boolean }
      current_actor_id: { Args: never; Returns: string }
      document_object_authorized: {
        Args: { p_bucket_id: string; p_name: string }
        Returns: boolean
      }
      document_object_pending_write_authorized: {
        Args: { p_bucket_id: string; p_name: string }
        Returns: boolean
      }
      get_access_management_catalog: { Args: never; Returns: Json }
      has_permission: {
        Args: { p_organization_id: string; p_permission_slug: string }
        Returns: boolean
      }
      is_current_transaction_entity_creation: {
        Args: {
          p_actor_id: string
          p_entity_id: string
          p_entity_type: string
          p_organization_id: string
        }
        Returns: boolean
      }
      is_initial_contact_for_current_transaction_client: {
        Args: {
          p_actor_id: string
          p_client_id: string
          p_external_id: string
          p_full_name: string
          p_organization_id: string
          p_relationship: string
          p_source: string
        }
        Returns: boolean
      }
      is_org_member: { Args: { p_organization_id: string }; Returns: boolean }
      is_staff_for_matter: { Args: { p_matter_id: string }; Returns: boolean }
      pending_document_object_exists: {
        Args: { p_document_id: string }
        Returns: boolean
      }
      pending_document_object_metadata: {
        Args: { p_document_id: string }
        Returns: Json
      }
      record_server_agent_action: {
        Args: {
          p_action_type: string
          p_actor_auth_user_id: string
          p_dashboard_session_id: string
          p_idempotency_key?: string
          p_matter_id?: string
          p_origin?: string
          p_result_metadata?: Json
          p_status: string
        }
        Returns: string
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
  public: {
    Tables: {
      [_ in never]: never
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      [_ in never]: never
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  dashboard_api: {
    Enums: {},
  },
  legal_ops: {
    Enums: {},
  },
  public: {
    Enums: {},
  },
} as const
