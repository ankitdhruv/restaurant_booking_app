import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../auth/login_screen.dart';


class AdminProfileScreen extends StatefulWidget {

  const AdminProfileScreen({super.key});


  @override
  State<AdminProfileScreen> createState()
  => _AdminProfileScreenState();

}



class _AdminProfileScreenState extends State<AdminProfileScreen>{


  @override
  Widget build(BuildContext context){

    final user=context.watch<AuthProvider>().user;


    return Scaffold(

      backgroundColor:AppTheme.background,


      appBar:AppBar(

        title:const Text("Profile"),

        automaticallyImplyLeading:false,


        actions:[

          IconButton(

            icon:const Icon(Icons.edit),

            onPressed:(){

              _editProfile(context);

            },

          )

        ],

      ),



      body:ListView(

        padding:const EdgeInsets.all(20),


        children:[



          Center(

            child:Column(

              children:[


                Container(

                  width:80,
                  height:80,

                  decoration:const BoxDecoration(

                    color:AppTheme.primary,

                    shape:BoxShape.circle,

                  ),


                  child:Center(

                    child:Text(

                      user?.name.isNotEmpty==true
                          ? user!.name[0].toUpperCase()
                          :"A",


                      style:GoogleFonts.dmSans(

                        color:Colors.white,

                        fontSize:32,

                        fontWeight:FontWeight.bold,

                      ),

                    ),

                  ),

                ),



                const SizedBox(height:16),



                Text(

                  user?.name ?? "",

                  style:GoogleFonts.dmSans(

                      color:Colors.white,

                      fontSize:22,

                      fontWeight:FontWeight.bold

                  ),

                ),



                const SizedBox(height:5),



                Text(

                  user?.email ?? "",

                  style:GoogleFonts.dmSans(

                      color:AppTheme.textMuted

                  ),

                ),




                const SizedBox(height:8),



                Container(

                  padding:const EdgeInsets.symmetric(

                      horizontal:12,

                      vertical:5

                  ),


                  decoration:BoxDecoration(

                    color:AppTheme.warning.withValues(alpha:0.1),

                    borderRadius:BorderRadius.circular(20),

                    border:Border.all(

                        color:AppTheme.warning.withValues(alpha:0.3)

                    ),

                  ),



                  child:Text(

                    "Restaurant Owner",

                    style:GoogleFonts.dmSans(

                        color:AppTheme.warning,

                        fontSize:12

                    ),

                  ),

                )


              ],

            ),

          ),






          const SizedBox(height:32),




          _tile(

              Icons.person_outline,

              "Full Name",

              user?.name ?? ""

          ),




          _tile(

              Icons.email_outlined,

              "Email",

              user?.email ?? ""

          ),




          _tile(

              Icons.phone_outlined,

              "Phone",

              user?.phone ?? ""

          ),






          const SizedBox(height:32),




          SizedBox(

            width:double.infinity,


            child:OutlinedButton.icon(

              onPressed:()async{


                await context
                    .read<AuthProvider>()
                    .signOut();



                if(context.mounted){


                  Navigator.pushAndRemoveUntil(

                      context,

                      MaterialPageRoute(

                          builder:(_)=>const LoginScreen()

                      ),

                          (route)=>false

                  );

                }

              },




              icon:const Icon(

                  Icons.logout,

                  color:AppTheme.error

              ),



              label:Text(

                "Sign Out",

                style:GoogleFonts.dmSans(

                    color:AppTheme.error,

                    fontWeight:FontWeight.bold

                ),

              ),



              style:OutlinedButton.styleFrom(

                side:const BorderSide(

                    color:AppTheme.error

                ),

                padding:const EdgeInsets.symmetric(

                    vertical:14

                ),


                shape:RoundedRectangleBorder(

                    borderRadius:BorderRadius.circular(12)

                ),

              ),

            ),

          )


        ],

      ),

    );

  }









// ================= EDIT PROFILE =================



  void _editProfile(BuildContext context){



    final user=context.read<AuthProvider>().user;




    final nameController=
    TextEditingController(

        text:user?.name

    );




    final phoneController=
    TextEditingController(

        text:user?.phone

    );





    showDialog(

        context:context,


        builder:(ctx){


          return AlertDialog(


            backgroundColor:AppTheme.surface,


            title:Text(

              "Edit Profile",

              style:GoogleFonts.dmSans(

                  color:Colors.white

              ),

            ),





            content:Column(

              mainAxisSize:MainAxisSize.min,


              children:[


                TextField(

                  controller:nameController,


                  style:const TextStyle(

                      color:Colors.white

                  ),


                  decoration:const InputDecoration(

                      labelText:"Name"

                  ),

                ),





                TextField(

                  controller:phoneController,


                  keyboardType:TextInputType.phone,


                  style:const TextStyle(

                      color:Colors.white

                  ),


                  decoration:const InputDecoration(

                      labelText:"Phone"

                  ),

                ),


              ],

            ),





            actions:[


              TextButton(


                onPressed:()async{


                  await FirebaseFirestore.instance
                      .collection("users")
                      .doc(user!.uid)
                      .update({

                    "name": nameController.text.trim(),

                    "phone": phoneController.text.trim(),

                  });


// update provider instantly

                  context.read<AuthProvider>().updateProfile(

                    name: nameController.text.trim(),

                    phone: phoneController.text.trim(),

                  );



                  if(!mounted)return;


                  Navigator.pop(context);




                  ScaffoldMessenger.of(context)

                      .showSnackBar(

                      const SnackBar(

                          content:Text(

                              "Profile Updated Successfully"

                          )

                      )

                  );



                },




                child:const Text(

                    "UPDATE"

                ),


              )


            ],



          );


        }

    );


  }









  Widget _tile(

      IconData icon,

      String label,

      String value

      ){



    return Container(


      margin:const EdgeInsets.only(

          bottom:10

      ),



      padding:const EdgeInsets.all(14),




      decoration:BoxDecoration(


        color:AppTheme.surface,


        borderRadius:BorderRadius.circular(12),


        border:Border.all(

            color:AppTheme.cardBorder

        ),

      ),





      child:Row(


        children:[



          Icon(

              icon,

              color:AppTheme.textMuted,

              size:20

          ),




          const SizedBox(width:12),




          Expanded(

            child:Column(

              crossAxisAlignment:CrossAxisAlignment.start,


              children:[



                Text(

                  label,


                  style:GoogleFonts.dmSans(

                      color:AppTheme.textMuted,

                      fontSize:11

                  ),

                ),




                Text(

                  value,


                  style:GoogleFonts.dmSans(

                      color:Colors.white,

                      fontSize:14

                  ),

                ),



              ],

            ),

          )



        ],

      ),

    );


  }



}