Shader "UI/Blur/UIBlur" {
    Properties {
        _TintColor ("Tint Color", Color) = (1, 1, 1, 0.2)
        _Size ("Spacing", Range(0, 200)) = 5
        _Vibrancy ("Vibrancy", Range(0, 2)) = 0.2
        [HideInInspector] _StencilComp ("Stencil Comparison", Float) = 8
        [HideInInspector] _Stencil ("Stencil ID", Float) = 0
        [HideInInspector] _StencilOp ("Stencil Operation", Float) = 0
        [HideInInspector] _StencilWriteMask ("Stencil Write Mask", Float) = 255
        [HideInInspector] _StencilReadMask ("Stencil Read Mask", Float) = 255
        [Toggle(BLUR_PLANE)] _IsBlurPlane ("Is Scene Blur Plane", Float) = 0
        [Toggle(USE_MASK)] _UseMask ("Use Mask", Float) = 0
        _MaskLerp ("Mask Lerp", Range(0, 1)) = 1
        _Mask ("Mask", 2D) = "white" {}
        [HideInInspector] _BlurPlaneVibranceOffset ("", Float) = 0
    }

    SubShader {
        Tags {
            "IGNOREPROJECTOR"="true"
            "QUEUE"="Transparent"
            "RenderType"="Opaque"
        }

        ZClip On
        ZWrite Off
        Cull Off

        CGINCLUDE
        #include "UnityCG.cginc"

        
        
        #define UIBLUR_APPLY_TINT 0

        
        
        
        
        
        
        
        #define UIBLUR_PLANE_FIXED_DEPTH 1
        #define UIBLUR_PLANE_REF_W 60.0

        
        
        
        
        #define UIBLUR_LIMIT_STEP 1
        #define UIBLUR_MAX_STEP_PX 8.0

        sampler2D _GrabTexture;
        float4 _GrabTexture_TexelSize;
        sampler2D _Mask;
        float4 _Mask_ST;
        float4 _TintColor;
        float _Size;
        float _Vibrancy;
        float _MaskLerp;
        float _BlurPlaneVibranceOffset;
        float2 _HeroWorldPos;   

        struct appdata {
            float4 vertex : POSITION;
        };

        struct v2f {
            float4 pos     : SV_POSITION;
            float4 grabPos : TEXCOORD0;   
            float2 maskUV  : TEXCOORD1;
        };

        v2f vert(appdata v)
        {
            v2f o;
            o.pos = UnityObjectToClipPos(v.vertex);
            o.grabPos = ComputeGrabScreenPos(o.pos);
            o.maskUV = float2(0, 0);

            #if defined(USE_MASK)
                
                float4 sp = ComputeScreenPos(o.pos);
                float2 screenUV = sp.xy / sp.w;

                float4 heroClip = mul(UNITY_MATRIX_VP, float4(_HeroWorldPos, 0.0, 1.0));
                float4 hp = ComputeScreenPos(heroClip);
                float2 heroUV = hp.xy / hp.w;

                float2 m = screenUV - (heroUV - 0.5);
                o.maskUV = m * _Mask_ST.xy + _Mask_ST.zw;
            #endif

            return o;
        }

        static const float kW[9] = {
            0.05, 0.09, 0.12, 0.15, 0.18, 0.15, 0.12, 0.09, 0.05
        };

        float EffectiveSize(v2f i)
        {
            float s = _Size;
            #if defined(USE_MASK)
                float m = tex2D(_Mask, i.maskUV).x;
                s = lerp(_Size, _Size * m, _MaskLerp);
            #endif
            return s;
        }

        
        
        float4 Blur9(v2f i, float2 axis, float kern)
        {
            float w = max(i.grabPos.w, 1e-4);
            float2 baseUV = i.grabPos.xy / w;

            
            
            #if defined(BLUR_PLANE) && UIBLUR_PLANE_FIXED_DEPTH
                float stepPx = EffectiveSize(i) / UIBLUR_PLANE_REF_W;
            #else
                float stepPx = EffectiveSize(i) / w;
            #endif
            #if UIBLUR_LIMIT_STEP
                stepPx = min(stepPx, UIBLUR_MAX_STEP_PX);
            #endif
            float2 stepUV = axis * _GrabTexture_TexelSize.xy * (stepPx * kern);

            float4 acc = 0;
            [unroll]
            for (int t = 0; t < 9; t++) {
                acc += kW[t] * tex2D(_GrabTexture, baseUV + stepUV * (float)(t - 4));
            }
            return acc;
        }

        float4 fragV1(v2f i) : SV_Target { return Blur9(i, float2(0, 1), 1.61); }
        float4 fragH1(v2f i) : SV_Target { return Blur9(i, float2(1, 0), 1.61); }
        float4 fragV2(v2f i) : SV_Target { return Blur9(i, float2(0, 1), 1.00); }
        float4 fragH2(v2f i) : SV_Target { return Blur9(i, float2(1, 0), 1.00); }

        float4 fragFinal(v2f i) : SV_Target
        {
            float vib = _Vibrancy;
            #if defined(USE_MASK)
                float m = tex2D(_Mask, i.maskUV).x;
                vib = lerp(_Vibrancy, _Vibrancy * m, _MaskLerp);
            #endif
            #if defined(BLUR_PLANE)
                vib += _BlurPlaneVibranceOffset;
            #endif

            float4 c = tex2D(_GrabTexture, i.grabPos.xy / max(i.grabPos.w, 1e-4));
            c.rgb *= (1.0 + vib);

            #if UIBLUR_APPLY_TINT
                c.rgb = lerp(c.rgb, _TintColor.rgb, _TintColor.a);
            #endif

            return c;
        }
        ENDCG

        GrabPass { }
        Pass {
            Name "VERTICAL"
            Tags { "LIGHTMODE"="ALWAYS" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragV1
            #pragma target 3.0
            #pragma shader_feature BLUR_PLANE
            #pragma shader_feature USE_MASK
            ENDCG
        }

        GrabPass { }
        Pass {
            Name "HORIZONTAL"
            Tags { "LIGHTMODE"="ALWAYS" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragH1
            #pragma target 3.0
            #pragma shader_feature BLUR_PLANE
            #pragma shader_feature USE_MASK
            ENDCG
        }

        GrabPass { }
        Pass {
            Name "VERTICAL"
            Tags { "LIGHTMODE"="ALWAYS" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragV2
            #pragma target 3.0
            #pragma shader_feature BLUR_PLANE
            #pragma shader_feature USE_MASK
            ENDCG
        }

        GrabPass { }
        Pass {
            Name "HORIZONTAL"
            Tags { "LIGHTMODE"="ALWAYS" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragH2
            #pragma target 3.0
            #pragma shader_feature BLUR_PLANE
            #pragma shader_feature USE_MASK
            ENDCG
        }

        GrabPass { }
        Pass {
            Name "COMPOSITE"
            Tags { "LIGHTMODE"="ALWAYS" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragFinal
            #pragma target 3.0
            #pragma shader_feature BLUR_PLANE
            #pragma shader_feature USE_MASK
            ENDCG
        }
    }
}