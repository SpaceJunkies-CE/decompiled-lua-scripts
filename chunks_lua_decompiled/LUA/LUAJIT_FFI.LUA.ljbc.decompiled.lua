ffi = require("ffi")

ffi.cdef([[
 		
    typedef struct _Vec2D { float x, y; } Vec2D;	
	float   Vector2_mul(const Vec2D& _lhs, const Vec2D& _rhs);
	void    Vector2_mul_scalar(Vec2D& _result, const Vec2D& _lhs, float _scalar);
	void    Vector2_div_scalar(Vec2D& _result, const Vec2D& _lhs, float _scalar);
	bool    Vector2_eq(const Vec2D& _lhs, const Vec2D& _rhs);
	float   Vector2_sqrNorm(const Vec2D& _lhs);
	float   Vector2_norm(const Vec2D& _lhs);
	void    Vector2_normalize(Vec2D& _result, Vec2D& _lhs, bool dontModify);
	
	typedef struct __declspec(align(16)) _Vec4D { float x, y, z, w; } Vec4D;			
	float   Vector4_mul(const Vec4D& _lhs, const Vec4D& _rhs);
	void    Vector4_mul_scalar(Vec4D& _result, const Vec4D& _lhs, float _scalar);
	void    Vector4_div_scalar(Vec4D& _result, const Vec4D& _lhs, float _scalar);
	bool    Vector4_eq(const Vec4D& _lhs, const Vec4D* _rhs);
	void	Vector4_pow(Vec4D& _result, const Vec4D& _lhs, const Vec4D& _rhs);
	float   Vector4_sqrNorm(const Vec4D& _lhs);
	float   Vector4_norm(const Vec4D& _lhs);
	void    Vector4_normalize(Vec4D& _result, Vec4D& _lhs, bool dontModify);

	typedef struct __declspec(align(16)) _Matrix44 {
        union {
            struct {
                float m11, m12, m13, m14;
                float m21, m22, m23, m24;
                float m31, m32, m33, m34;
                float m41, m42, m43, m44;
            };
            struct {
                struct _Vec4D I, J, K, T;
            };
        };        
    } Matrix44;	
	
	void    Matrix44_mul(Matrix44& _result, const Matrix44& _lhs, const Matrix44& _rhs);
	void    Matrix44_mul_vector(Vec4D& _result, const Matrix44& _lhs, const Vec4D& _rhs);
	void    Matrix44_mul_scalar(Matrix44& _result, const Matrix44& _lhs, float _scalar);
	bool    Matrix44_eq(const Matrix44& _lhs, const Matrix44* _rhs);
	
	
	typedef struct  __declspec(align(16)) _CollisionReport
	{
		struct _Vec4D		CurrentBodyLocalPoint, CurrentBodyWorldPoint,
							OtherBodyLocalPoint, OtherBodyWorldPoint,
							CurrentBodyWorldNormal, OtherBodyWorldNormal,
							CurrentBodyLinearVelocity, OtherBodyLinearVelocity,
							CurrentBodyAngularVelocity,OtherBodyAngularVelocity,
							ContactDirection;
		int 				MediaIndex, OtherBodyShapeIndex, CurrentBodyShapeIndex;
        double			    OtherShapeId, CurrentShapeId;
		float 				PenetrationDistance;
	} CollisionReport;

	typedef struct  __declspec(align(16)) _RaycastReport
	{
		struct _Vec4D		HitPoint, Normal;
		int 				MediaIndex, ShapeIndex, Material;
		double 				ShapeId;
		float 				Distance;
	} RaycastReport;

	typedef struct  __declspec(align(16)) _QueryDesc
	{
		struct _Vec4D	ShapeSize;
		unsigned 		ShapeType, IncludeColFlags, ExcludeColFlags, MaxResultsCount; 		
		bool			TestAABoxOnly, TestBackFaces;
	} QueryDesc;

	
	]])

local _CScript = ffi.C
local _Vec2D_ctor = nil
local Vec2D_mt = {
	__add = function (a, b)
		return _Vec2D_ctor(a.x + b.x, a.y + b.y)
	end,
	__sub = function (a, b)
		return _Vec2D_ctor(a.x - b.x, a.y - b.y)
	end,
	__unm = function (a, b)
		return _Vec2D_ctor(-a.x, -a.y)
	end,
	__mul = function (a, b)
		if type(b) == "number" then
			local result = _Vec2D_ctor()

			_CScript.Vector2_mul_scalar(result, a, b)

			return result
		elseif type(a) == "number" then
			local result = _Vec2D_ctor()

			_CScript.Vector2_mul_scalar(result, b, a)

			return result
		else
			return _CScript.Vector2_mul(a, b)
		end
	end,
	__div = function (a, b)
		local result = _Vec2D_ctor()

		_CScript.Vector2_div_scalar(result, a, b)

		return result
	end,
	__eq = function (a, b)
		if b == nil then
			return false
		else
			return _CScript.Vector2_eq(a, b)
		end
	end,
	__tostring = function (self)
		return "{x=" .. self.x .. " ,y=" .. self.y .. "}"
	end,
	__index = {
		Norm = _CScript.Vector2_norm,
		SqrNorm = _CScript.Vector2_sqrNorm,
		Normalize = function (a, dontModify)
			local result = _Vec2D_ctor()

			_CScript.Vector2_normalize(result, a, dontModify or false)

			return result
		end,
		Clone = function (a)
			return _Vec2D_ctor(a)
		end
	}
}
_Vec2D_ctor = ffi.metatype("struct _Vec2D", Vec2D_mt)

registerFFI_Type(ffi.new("Vec2D"), "Vector2")
registerFFI_Type(ffi.new("Vec2D*"), "Vector2*")
registerFFI_Type(ffi.new("Vec2D&"), "Vector2&")
registerFFI_Type(ffi.new("Vec2D[?]", 2), "Vector2[2]")

local _Vec4D_ctor = nil
local Vec4D_mt = {
	__add = function (a, b)
		return _Vec4D_ctor(a.x + b.x, a.y + b.y, a.z + b.z, a.w + b.w)
	end,
	__sub = function (a, b)
		return _Vec4D_ctor(a.x - b.x, a.y - b.y, a.z - b.z, a.w - b.w)
	end,
	__unm = function (a, b)
		return _Vec4D_ctor(-a.x, -a.y, -a.z, -a.w)
	end,
	__mul = function (a, b)
		if type(b) == "number" then
			local result = _Vec4D_ctor()

			_CScript.Vector4_mul_scalar(result, a, b)

			return result
		elseif type(a) == "number" then
			local result = _Vec4D_ctor()

			_CScript.Vector4_mul_scalar(result, b, a)

			return result
		elseif ffi.istype("struct _Matrix44", b) then
			local result = _Vec4D_ctor()

			_CScript.Matrix44_mul_vector(result, b, a)

			return result
		else
			return _CScript.Vector4_mul(a, b)
		end
	end,
	__div = function (a, b)
		local result = _Vec4D_ctor()

		_CScript.Vector4_div_scalar(result, a, b)

		return result
	end,
	__eq = function (a, b)
		if b == nil then
			return false
		else
			return _CScript.Vector4_eq(a, b)
		end
	end,
	__tostring = function (self)
		return "{x=" .. self.x .. " ,y=" .. self.y .. " ,z=" .. self.z .. " ,w=" .. self.w .. "}"
	end,
	__pow = function (a, b)
		local result = _Vec4D_ctor()

		_CScript.Vector4_pow(result, a, b)

		return result
	end,
	__index = {
		Norm = _CScript.Vector4_norm,
		SqrNorm = _CScript.Vector4_sqrNorm,
		Normalize = function (a, dontModify)
			local result = _Vec4D_ctor()

			_CScript.Vector4_normalize(result, a, dontModify or false)

			return result
		end,
		Clone = function (a)
			return _Vec4D_ctor(a)
		end
	}
}
_Vec4D_ctor = ffi.metatype("struct _Vec4D", Vec4D_mt)

registerFFI_Type(ffi.new("struct _Vec4D"), "Vector4")
registerFFI_Type(ffi.new("struct _Vec4D*"), "Vector4*")
registerFFI_Type(ffi.new("struct _Vec4D&"), "Vector4&")
registerFFI_Type(ffi.new("struct _Vec4D[?]", 2), "Vector4[2]")

local _Matrix44_ctor = nil
local Matrix44_mt = {
	__mul = function (a, b)
		if type(b) == "number" then
			local result = _Matrix44_ctor()

			_CScript.Matrix44_mul_scalar(result, a, b)

			return result
		elseif ffi.istype("struct _Vec4D", b) then
			local result = _Vec4D_ctor()

			_CScript.Matrix44_mul_vector(result, a, b)

			return result
		else
			local result = _Matrix44_ctor()

			_CScript.Matrix44_mul(result, a, b)

			return result
		end
	end,
	__eq = function (a, b)
		if b == nil then
			return false
		else
			return _CScript.Matrix44_eq(a, b)
		end
	end,
	__tostring = function (self)
		return "{I=" .. tostring(self.I) .. " ,J=" .. tostring(self.J) .. " ,K=" .. tostring(self.K) .. " ,T=" .. tostring(self.T) .. "}"
	end,
	__index = {
		Clone = function (a)
			return _Matrix44_ctor(a)
		end
	}
}
_Matrix44_ctor = ffi.metatype("struct _Matrix44", Matrix44_mt)

registerFFI_Type(ffi.new("struct _Matrix44"), "Matrix44")
registerFFI_Type(ffi.new("struct _Matrix44*"), "Matrix44*")
registerFFI_Type(ffi.new("struct _Matrix44&"), "Matrix44&")
registerFFI_Type(ffi.new("struct _Matrix44[?]", 2), "Matrix44[2]")

local _CollisionReport_ctor = ffi.typeof("struct _CollisionReport")

registerFFI_Type(ffi.new("struct _CollisionReport"), "CollisionReport")
registerFFI_Type(ffi.new("struct _CollisionReport*"), "CollisionReport*")
registerFFI_Type(ffi.new("struct _CollisionReport&"), "CollisionReport&")
registerFFI_Type(ffi.new("struct _CollisionReport[?]", 2), "CollisionReport[2]")

local _RaycastReport_ctor = ffi.typeof("struct _RaycastReport")

registerFFI_Type(ffi.new("struct _RaycastReport"), "RaycastReport")
registerFFI_Type(ffi.new("struct _RaycastReport*"), "RaycastReport*")
registerFFI_Type(ffi.new("struct _RaycastReport&"), "RaycastReport&")
registerFFI_Type(ffi.new("struct _RaycastReport[?]", 2), "RaycastReport[2]")

local _QueryDesc_ctor = ffi.typeof("struct _QueryDesc")

registerFFI_Type(ffi.new("struct _QueryDesc"), "QueryDesc")
registerFFI_Type(ffi.new("struct _QueryDesc*"), "QueryDesc*")
registerFFI_Type(ffi.new("struct _QueryDesc&"), "QueryDesc&")
registerFFI_Type(ffi.new("struct _QueryDesc[?]", 2), "QueryDesc[2]")
