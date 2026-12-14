import {database} from '@/lib/supabase';
import {NextResponse} from 'next/server';
import {z} from 'zod';
const input=z.object({action:z.enum(['site','shift','attendance','report','review','handover','confirm','announcement','ack','close','availability']),payload:z.record(z.string(),z.unknown()),key:z.uuid()});
export async function POST(req:Request){const db=await database();if(!db)return NextResponse.json({error:'Connect Supabase to save operational data.'},{status:503});const {data:{user}}=await db.auth.getUser();if(!user)return NextResponse.json({error:'Sign in required'},{status:401});const parsed=input.safeParse(await req.json());if(!parsed.success)return NextResponse.json({error:'Invalid request'},{status:400});const {action,payload,key}=parsed.data;const {data,error}=await db.rpc('operate',{operation:action,payload,request_key:key});return NextResponse.json(error?{error:error.message}:{data},{status:error?400:200});}
