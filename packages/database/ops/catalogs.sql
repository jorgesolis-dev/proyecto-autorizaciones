-- Solo catálogos sin identidades ni credenciales. No inventa sedes, horarios ni personas.
BEGIN;
INSERT INTO roles(code,name) VALUES ('OPERADOR','Operador'),('AREA','Responsable de área'),('SUPERVISOR_CALIDAD','Supervisor / calidad'),('ADMIN','Administrador'),('AUDITOR','Auditor') ON CONFLICT(code) DO NOTHING;
INSERT INTO categories(code,name,base_priority) VALUES
('ATENCION_MEDICA','Atención médica','ALTA'),('GUARDIA','Guardia','ALTA'),('TURNOS','Turnos','BAJA'),('DEMORAS','Demoras','MEDIA'),('FACTURACION','Facturación','MEDIA'),('CONVENIOS','Obras sociales / prepagas','MEDIA'),('TRATO','Trato del personal','MEDIA'),('INTERNACION','Internación','ALTA'),('LABORATORIO','Laboratorio / estudios','MEDIA'),('HIGIENE','Higiene e infraestructura','BAJA'),('MEDICACION','Medicación','ALTA'),('SEGURIDAD_PACIENTE','Seguridad del paciente','CRITICA'),('DATOS_PERSONALES','Datos personales / historia clínica','ALTA'),('ACCESIBILIDAD','Accesibilidad','MEDIA') ON CONFLICT(code) DO NOTHING;
COMMIT;
